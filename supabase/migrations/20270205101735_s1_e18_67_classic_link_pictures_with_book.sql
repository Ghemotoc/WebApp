-- The link picture of a classic shows the book beside its title, like a member's story (S1-E18-67; Robert,
-- 2 January 2027; Sasha's picture 163).
--
-- The picture quotes no line of the book any more, so no chapter text goes to the drawing. There are more than
-- 23,000 classics, so an older picture is drawn again only when somebody opens its link. Until then, and while
-- the new one is drawn, a link keeps the older picture.

/* ---------- 1. What a picture shows: no chapter text any more ---------- */

/**
 * link_card_story_details: what a story's or a classic's link picture shows.
 *
 * Input: the story. Returns: its public details; null when the story has no public preview. Errors: none.
 * Internal: link_card_details(). Only the worker of the link pictures reads it, with the service role.
 */
create or replace function public.link_card_story_details(story_id uuid) returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  story public.stories;
  card_language text;
begin
  -- Step 1: a live story with a public preview, as get_link_preview() decides.
  select * into story from public.stories
  where stories.id = story_id and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  story := public.story_as_shown(story);
  card_language := public.link_card_language(story.language_code);
  -- Step 2: the details. Every story's cover is drawn in its colour, except an Adult story with
  -- sexual content or nudity, or an Erotica (18+) genre: that one gets the plain cover ('plain';
  -- Robert, 11 Dec 2026). An automatic or uploaded cover sends the automatic design's colour, the
  -- one the site draws for it (automatic_cover_background()).
  return jsonb_build_object(
    'kind', case when story.classic_author_id is null then 'story' else 'classic' end,
    'language', card_language,
    'title', story.title,
    -- A classic names its author; anyone else is named by pen name, else "@username".
    'writer', (select coalesce(
                 (select classic_authors.name from public.classic_authors
                  where classic_authors.id = story.classic_author_id),
                 public.link_card_writer_name(profiles.handle, profiles.pen_name))
               from public.profiles where profiles.id = story.user_id),
    'blurb', nullif(btrim(story.blurb), ''),
    'rating', story.rating,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, card_language),
    'completion', story.completion_status,
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = story.id and chapters.status = 'published'
                        and chapters.deleted_at is null),
    'year', case when story.classic_author_id is not null then story.first_published_year end,
    -- HISTDOC-1 (board B25): the card says "Historical text" and "Adult", never its genre.
    'historical_document', story.context_note is not null,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      -- ANTHEM-FLAGS-1: an official national anthem's cover has the flag's colour, as on the site.
      'anthem_flag', (select works.flag_country from public.classic_works as works
                      where works.story_id = story.id and works.anthem_kind = 'national_official'),
      -- HISTDOC-1 (board B25): a historical document always draws the plain cover.
      'plain', public.link_card_cover_is_plain(story))
      -- S1-E18-61: the writer's own picture, only where a visitor may see it in every country.
      || public.link_card_own_cover(story));
end;
$$;
comment on function public.link_card_story_details(uuid) is
  'Internal: what a story''s or a classic''s link picture may show: public details and the cover, never a line of its text (S1-E18-67).';

/**
 * link_card_fingerprint: one short text that changes when a picture would look different.
 * Input: what the picture shows. Returns: the text. Errors: none. Internal: the worker's functions.
 */
create or replace function public.link_card_fingerprint(details jsonb) returns text
language sql immutable set search_path = ''
as $$
  select md5(public.link_card_drawing_version() || ':' || details::text);
$$;
comment on function public.link_card_fingerprint(jsonb) is
  'Internal: a text that changes when a link picture would look different, so that the worker knows which to draw again.';

-- The job that drew the pictures of quoted poems again (S1-E5-21) has nothing left to do.
select cron.unschedule(job.jobname) from cron.job where job.jobname = 'mark-poem-link-cards';
drop function public.mark_poem_link_cards(integer);
drop function public.link_card_quotes_verse(jsonb);
delete from public.settings where key = 'poem_link_cards_walk';

/* ---------- 2. An older picture is drawn again when somebody asks for its link ---------- */

insert into public.settings (key, value, is_public, description) values
  ('classic_link_pictures_start', jsonb_build_object('starts_at', now() + interval '30 minutes'), false,
   'A classic''s link picture that was drawn before this moment shows no book yet and is drawn again when its link is opened. Written by the migration, half an hour ahead, so the new drawing is out first (S1-E18-67).');

/**
 * link_card_lacks_book: whether a classic's link picture is from before S1-E18-67.
 *
 * Input: a link picture's row. Returns: true for the picture of a classic that was drawn before the new look
 * began; false for any other, for a historical document (its picture didn't change) and until the new look
 * begins. Errors: none. Internal: link_card_of() and ask_for_link_picture().
 */
create function public.link_card_lacks_book(card public.link_cards) returns boolean
language sql stable security definer set search_path = ''
as $$
  select card.subject_kind = 'story' and card.file_path is not null
    and exists (select 1 from public.settings
                where settings.key = 'classic_link_pictures_start'
                  and now() >= (settings.value ->> 'starts_at')::timestamptz
                  and (card.drawn_at is null or card.drawn_at < (settings.value ->> 'starts_at')::timestamptz))
    and exists (select 1 from public.stories
                where stories.id = card.subject_id and stories.classic_author_id is not null
                  and stories.context_note is null);
$$;
revoke execute on function public.link_card_lacks_book(public.link_cards) from public, anon, authenticated;
comment on function public.link_card_lacks_book(public.link_cards) is
  'Internal: true when a classic''s link picture was drawn before it showed the book (S1-E18-67).';

/**
 * link_card_of: the drawn picture of one subject.
 *
 * Inputs: the kind and the subject. Returns: { path, alt }, and is_outdated: true when the picture should be
 * asked for again (ask_for_link_picture()); null while none is drawn. Errors: none.
 * Internal: get_link_preview() and the functions of the website's pages.
 */
create or replace function public.link_card_of(kind text, subject uuid) returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('path', link_cards.file_path, 'alt', link_cards.alt_text)
    || case when public.link_card_lacks_book(link_cards) then '{"is_outdated": true}'::jsonb else '{}'::jsonb end
  from public.link_cards
  where link_cards.subject_kind = kind and link_cards.subject_id = subject
    and link_cards.file_path is not null;
$$;
comment on function public.link_card_of(text, uuid) is
  'Internal: a subject''s drawn link picture as { path, alt }, with is_outdated when it should be asked for again (S1-E18-67).';

/**
 * ask_for_link_picture: has the older link picture of a classic drawn again.
 *
 * Input: the address of the story whose link somebody opened. Returns: nothing, so a caller learns nothing
 * about the story. Errors: none.
 * Who may use it: everybody, because the website calls it for a visitor while it sends a book's page. A call
 * changes something only once for each classic: after that its picture is due, new, or kept as it was because
 * the drawing failed three times. The worker draws the due ones one after the other, behind every new story
 * and every change, so many calls never draw many pictures at once and never hold up a member's story.
 */
create function public.ask_for_link_picture(story_slug text) returns void
language sql security definer set search_path = ''
as $$
  -- An empty version makes the worker draw the picture, also when its words are the same.
  update public.link_cards set stale = true, drawn_version = null
  from public.stories
  where stories.slug = story_slug and link_cards.subject_kind = 'story' and link_cards.subject_id = stories.id
    and not link_cards.stale and public.link_card_lacks_book(link_cards);
$$;
revoke execute on function public.ask_for_link_picture(text) from public;
grant execute on function public.ask_for_link_picture(text) to anon, authenticated;
comment on function public.ask_for_link_picture(text) is
  'Everybody: has a classic''s older link picture drawn again when its link is opened. Changes something once for each classic and returns nothing (S1-E18-67).';

/* ---------- 3. The worker: members first, and no second round after three failures ---------- */

/**
 * link_card_worker_release: lets go of a card that the worker claimed and didn't draw.
 * New in S1-E18-67: after three failures in a row the card also keeps the time of that last try.
 * Inputs: the card, and whether drawing it failed. Returns: nothing. Service role only.
 */
create or replace function public.link_card_worker_release(target_card_id uuid, is_failure boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
begin
  select * into card from public.link_cards where link_cards.id = target_card_id for update;
  -- Only a card that is still claimed; one saved or withdrawn meanwhile stays as it is.
  if not found or card.claimed_at is null then
    return;
  end if;
  if not is_failure then
    update public.link_cards set claimed_at = null where link_cards.id = card.id;
  elsif card.draw_failures + 1 >= 3 then
    update public.link_cards
    set claimed_at = null, draw_failures = 0, stale = public.link_card_cover_is_outdated(card),
        -- S1-E18-67: the time of the last try, so that a visitor can't ask for the same failure again.
        drawn_at = now()
    where link_cards.id = card.id;
    raise warning 'link card % (%) failed to draw three times in a row; due again on its next change',
      card.id, card.subject_kind;
  else
    update public.link_cards set claimed_at = null, draw_failures = card.draw_failures + 1
    where link_cards.id = card.id;
  end if;
end;
$$;
comment on function public.link_card_worker_release(uuid, boolean) is
  'Service role: lets go of a card that was claimed and not drawn; after three failures in a row it waits for its next change (LINKCARDS-V88, S1-E18-67).';

/**
 * link_card_worker_claim: the next cards to draw, with what each may show, and the files to delete.
 * New in S1-E18-67: a picture that only gets its new look comes last, and one that stopped the drawing three
 * times keeps the time of that last try.
 * Input: how many cards to draw, 50 at most. Returns: { due, withdrawn }; withdrawn names 500 files at most.
 * Service role only.
 */
create or replace function public.link_card_worker_claim(batch_size integer default 25)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
  details jsonb;
  version text;
  due jsonb := '[]'::jsonb;
  wanted_cards integer := least(greatest(coalesce(batch_size, 25), 1), 50);
begin
  -- S1-E18-61: first the files whose uploaded cover may not show any more, whatever state their card is in.
  perform public.link_card_withdraw_covers();
  for card in
    select * from public.link_cards
    where link_cards.stale
      and (link_cards.claimed_at is null or link_cards.claimed_at < now() - interval '5 minutes')
    -- S1-E18-67: a picture that only gets its new look waits behind every new story and every change.
    order by (link_cards.subject_kind in ('site', 'join', 'invite')) desc,
      (link_cards.drawn_version is null and link_cards.file_path is not null), link_cards.updated_at
    -- S1-E18-36: look at up to 200, because most cards the hourly job makes due have not changed.
    -- Only a changed card counts towards the batch; a batch of four unchanged ones used to end the call.
    limit 200
    for update skip locked
  loop
    exit when jsonb_array_length(due) >= wanted_cards;
    details := public.link_card_details(card.subject_kind, card.subject_id);
    -- S1-E18-61: a cover that went in this very moment, or one past the first thousand: the next call takes it.
    continue when card.cover_path is not null and card.cover_path is distinct from details #>> '{cover,picture}';
    -- Step 1: no card allowed any more: forget the file now (no 30-day grace) and write it down for deletion.
    if details is null then
      perform public.link_card_queue_deletion(array[card.file_path]);
      update public.link_cards
      set file_path = null, alt_text = null, drawn_version = null, stale = false, claimed_at = null,
          draw_failures = 0, previous_file_path = coalesce(card.file_path, card.previous_file_path),
          replaced_at = case when card.file_path is null then card.replaced_at end
      where link_cards.id = card.id;
      continue;
    end if;
    -- Step 2: a claim that ran out means the call that drew it died (the processor limit): count
    -- it, and give up on this card for now after three in a row.
    if card.claimed_at is not null then
      if card.draw_failures + 1 >= 3 then
        -- S1-E18-67: the time of the last try, so that a visitor can't ask for the same failure again.
        update public.link_cards set stale = false, claimed_at = null, draw_failures = 0, drawn_at = now()
        where link_cards.id = card.id;
        raise warning 'link card % (%) stopped drawing three times in a row; due again on its next change',
          card.id, card.subject_kind;
        continue;
      end if;
      card.draw_failures := card.draw_failures + 1;
    end if;
    version := public.link_card_fingerprint(details);
    -- Step 3: drawn (or found undrawable) from the same details and drawing already: nothing to do.
    if card.drawn_version = version then
      update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
      where link_cards.id = card.id;
      continue;
    end if;
    -- Step 4: due for drawing.
    update public.link_cards set claimed_at = now(), draw_failures = card.draw_failures
    where link_cards.id = card.id;
    due := due || jsonb_build_object('card_id', card.id, 'version', version, 'details', details,
      'failures', card.draw_failures);
  end loop;
  -- Step 5: the files that have to go, the oldest first, those of earlier calls too.
  return jsonb_build_object('due', due, 'withdrawn', (
    select coalesce(jsonb_agg(waiting.file_name order by waiting.created_at, waiting.file_name), '[]'::jsonb)
    from (select * from public.link_card_files_to_delete
          order by link_card_files_to_delete.created_at, link_card_files_to_delete.file_name limit 500) as waiting));
end;
$$;
comment on function public.link_card_worker_claim(integer) is
  'The link cards due for drawing with what each may show (the site, join and invitation cards first, pictures that only get a new look last), and the files of withdrawn cards; service role only (NEWLOOK-13b, LINKCARDS-V88, S1-E18-67).';
