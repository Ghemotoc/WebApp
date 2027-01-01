-- The link preview picture of a story or chapter shows the cover that its writer uploaded (S1-E18-61;
-- Robert, 1 Jan 2027).
--
-- Until now every uploaded cover was drawn as the automatic one. The database sends the address of the
-- uploaded picture to the link-cards Edge Function now, and only when a visitor without an account may
-- see that picture on the site (picture_is_visible(), the site's own rule). It sends none for a plain
-- cover, for a cover that staff hid, for a picture that was taken down and for a book that isn't open in
-- every country.
--
-- A link picture is a public file. So link_cards remembers which uploaded cover its file shows, and when
-- that cover is changed, hidden or taken down, the file and the one before it are deleted within minutes. A
-- file's name stays in link_card_files_to_delete until Storage says that the file is gone.
--
-- Stories with an uploaded cover are drawn again once, half an hour after this migration, because the
-- Edge Function goes out in the same release (docs/runbooks/scheduled-jobs.md).


/* ---------- 1. Which uploaded cover a file shows ---------- */

alter table public.link_cards add column cover_path text;
comment on column public.link_cards.cover_path is
  'The uploaded cover (covers bucket) that the file shows, or null. When it may not show any more, the file is deleted at once (S1-E18-61).';

/* ---------- 1b. Files that wait to be deleted ---------- */

create table public.link_card_files_to_delete (
  -- The file's random name in the link-cards bucket.
  file_name text primary key,
  created_at timestamptz not null default now(),
  constraint link_card_files_to_delete_name_shape check (file_name ~ '^[0-9a-f-]{36}\.png$')
);
comment on table public.link_card_files_to_delete is
  'kind: platform. Files of link cards that have to go, each kept until Storage says that it is gone, so a deletion that fails is tried again every two minutes (S1-E18-61). Written only by the link card worker''s functions.';
comment on column public.link_card_files_to_delete.file_name is 'The file''s random name in the link-cards bucket; it says nothing about the story or the writer.';

alter table public.link_card_files_to_delete enable row level security;
revoke all on public.link_card_files_to_delete from anon, authenticated, service_role;
grant select on public.link_card_files_to_delete to authenticated;
create policy link_card_files_to_delete_select_staff on public.link_card_files_to_delete
for select to authenticated using ((select public.staff_may('website_cms', 'view')));
comment on policy link_card_files_to_delete_select_staff on public.link_card_files_to_delete is
  'Allows staff with the Website area to see which link card files still wait to be deleted; visitors and members read none (S1-E18-61).';

/**
 * link_card_queue_deletion: writes down link card files that have to go.
 * Input: file names; empty ones are left out. Returns: nothing. A name that is there already stays once.
 * Who may use it: nobody from outside; the worker's functions call it.
 */
create function public.link_card_queue_deletion(names text[])
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.link_card_files_to_delete (file_name)
  select distinct name from unnest(names) as name where name is not null
  on conflict do nothing;
$$;
revoke execute on function public.link_card_queue_deletion(text[]) from public, anon, authenticated, service_role;
comment on function public.link_card_queue_deletion(text[]) is
  'Internal: writes down link card files that have to go, until Storage has deleted them (S1-E18-61).';

/**
 * link_card_worker_files_deleted: takes files off the list once Storage has deleted them.
 * Input: the file names. Returns: how many were on the list. Who may use it: the service role only; the
 * link-cards Edge Function calls it after a deletion that worked.
 */
create function public.link_card_worker_files_deleted(names text[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  taken_off integer;
begin
  delete from public.link_card_files_to_delete where file_name = any(names);
  get diagnostics taken_off = row_count;
  return taken_off;
end;
$$;
revoke execute on function public.link_card_worker_files_deleted(text[]) from public, anon, authenticated;
grant execute on function public.link_card_worker_files_deleted(text[]) to service_role;
comment on function public.link_card_worker_files_deleted(text[]) is
  'Takes link card files off the list of files to delete, once Storage has deleted them (S1-E18-61). Service role only: the link-cards Edge Function.';


/* ---------- 2. Which uploaded cover may show ---------- */

/**
 * link_card_cover_is_plain: true when a story's link picture must draw the plain cover: a historical document
 * (HISTDOC-1), or an Adult story with sexual content or nudity, or in an Erotica (18+) genre (Robert, 11 Dec
 * 2026). Input: the story. Returns: true or false.
 * Who may use it: nobody from outside; link_card_story_details() and link_card_own_cover() call it, so the
 * rule is written once.
 */
create function public.link_card_cover_is_plain(story public.stories)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select story.context_note is not null or (story.rating = '18_plus' and (
    coalesce(story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[], false)
    or exists (select 1 from public.genres
               where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus')));
$$;
revoke execute on function public.link_card_cover_is_plain(public.stories) from public, anon, authenticated;
comment on function public.link_card_cover_is_plain(public.stories) is
  'Internal: true when a story''s link picture must draw the plain cover (S1-E18-61; the rule is Robert''s of 11 Dec 2026 and HISTDOC-1).';

/**
 * link_card_own_cover: the address of a story's uploaded cover for its link picture, when a visitor may see it.
 * Input: the story as readers see it (story_as_shown()). Returns: {"picture": path}, or {} when there is
 * nothing to show. An empty answer leaves every other card as it was, so none is drawn again for nothing.
 * Who may use it: nobody from outside; link_card_story_details() calls it.
 */
create function public.link_card_own_cover(story public.stories)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when story.cover_kind = 'upload' and story.cover_tall_path is not null
      -- A plain cover never shows its picture: the same test as 'plain' in link_card_story_details().
      and not public.link_card_cover_is_plain(story)
      -- One file is the same in every country, so a book that is closed in one shows no picture.
      and cardinality(story.hidden_in_countries) = 0
      -- The site's own rule for a visitor: passed, not taken down, not hidden, and the story opens.
      and public.picture_is_visible('covers', story.cover_tall_path)
    then jsonb_build_object('picture', story.cover_tall_path)
    else '{}'::jsonb
  end;
$$;
revoke execute on function public.link_card_own_cover(public.stories) from public, anon, authenticated;
comment on function public.link_card_own_cover(public.stories) is
  'Internal: the uploaded cover that a story''s link picture may show, only when a visitor may see it on the site (S1-E18-61).';

/* ---------- 3. The story's card ---------- */

/**
 * link_card_story_details: what the link picture of one story may show (NEWLOOK-13b; as of ADULT-18b).
 * New in S1-E5-55: a classic's opening is left out unless the book is open in every country.
 * New in S1-E18-61: the address of the writer's own cover, where a visitor may see it.
 *
 * Inputs: the story's ID. Returns: the details as JSON, or null for a story without a public preview.
 * Errors: none.
 * Who may use it: nobody directly; only the database's own link card functions call it.
 */
create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path = ''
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
  -- Robert, 11 Dec 2026, replacing P07's plain cover for every Young Adult and Adult story). An
  -- automatic or uploaded cover sends the automatic design's colour, the one the site draws for
  -- it (automatic_cover_background()).
  return jsonb_build_object(
    'kind', case when story.classic_author_id is null then 'story' else 'classic' end,
    'language', card_language,
    'title', story.title,
    -- LINKCARDS-FIT (canvas Version 94): a classic names its author; anyone else is named by
    -- pen name, else "@username", as every card writes a member's name.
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
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    -- HISTDOC-1 (board B25): a historical document's card quotes nothing; nor does an Adult classic's,
    -- nor one whose first chapter is 18+ by itself (ADULT-18b).
    -- S1-E5-55: nor a book that isn't open in every country. A picture is the same file for
    -- everybody, so it shows only what the book's page shows everywhere (as get_shared_passage()).
    'opening', case when story.classic_author_id is not null and story.context_note is null
                         and story.rating <> '18_plus'
                         and cardinality(story.hidden_in_countries) = 0 then
      (select case when public.chapter_rating_shown(story, chapters) <> '18_plus'
                   then left(chapters.published_body, 1200) end
       from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      -- ANTHEM-FLAGS-1 (DESIGN, 16 Dec 2026, 20:37 UTC, board P02 follows the cover): an official
      -- national anthem's card draws its cover in the flag's colour, as the site does; the card's
      -- details change, so its stored picture is redrawn on its own.
      'anthem_flag', (select works.flag_country from public.classic_works as works
                      where works.story_id = story.id and works.anthem_kind = 'national_official'),
      -- HISTDOC-1 (board B25): a historical document always draws the plain cover.
      'plain', public.link_card_cover_is_plain(story))
      -- S1-E18-61: the writer's own picture, only where a visitor may see it in every country.
      || public.link_card_own_cover(story));
end;
$$;


/* ---------- 4. Drawing, saving and deleting ---------- */

/**
 * link_card_cover_is_outdated: true when a card's files show an uploaded cover that the writer changed, or
 * that may not show any more. Input: the card. Returns: true or false; false for a card that shows none.
 * Who may use it: nobody from outside; the worker's functions call it, so the test is written once.
 */
create function public.link_card_cover_is_outdated(card public.link_cards)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case when card.cover_path is null then false
    else card.cover_path is distinct from
      public.link_card_details(card.subject_kind, card.subject_id) #>> '{cover,picture}' end;
$$;
revoke execute on function public.link_card_cover_is_outdated(public.link_cards) from public, anon, authenticated;
comment on function public.link_card_cover_is_outdated(public.link_cards) is
  'Internal: true when a link card''s files show an uploaded cover that changed or may not show any more (S1-E18-61).';

/**
 * link_card_withdraw_covers: lets every due card go of the files that show an outdated cover, and writes
 * those files down for deletion. It looks at all of them before any card is drawn, also at a card that is
 * being drawn or that failed before, so none waits behind a long queue. Takes nothing, returns nothing.
 * The card then starts afresh: it is due, without failures.
 * Who may use it: nobody from outside; link_card_worker_claim() calls it first.
 */
create function public.link_card_withdraw_covers()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  card public.link_cards;
begin
  for card in
    select * from public.link_cards
    where link_cards.stale and link_cards.cover_path is not null
    order by link_cards.updated_at
    limit 1000
    for update skip locked
  loop
    continue when not public.link_card_cover_is_outdated(card);
    -- Both files go now, without the 30 days that a replaced file usually has.
    perform public.link_card_queue_deletion(array[card.file_path, card.previous_file_path]);
    update public.link_cards
    set file_path = null, alt_text = null, drawn_version = null, cover_path = null,
        previous_file_path = null, replaced_at = null, claimed_at = null, draw_failures = 0
    where link_cards.id = card.id;
  end loop;
end;
$$;
revoke execute on function public.link_card_withdraw_covers() from public, anon, authenticated;
comment on function public.link_card_withdraw_covers() is
  'Internal: takes the files with an outdated uploaded cover from every due link card and writes them down for deletion (S1-E18-61).';

/**
 * link_card_worker_release: lets go of a card the worker couldn't draw, as in LINKCARDS-V88: a failure
 * counts, and the third in a row stops the card being due until its next change.
 * New in S1-E18-61: a card whose files show an outdated cover stays due, so those files still go.
 * Inputs: the card and whether drawing it failed. Returns: nothing. Internal: link_card_worker_save().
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
    set claimed_at = null, draw_failures = 0, stale = public.link_card_cover_is_outdated(card)
    where link_cards.id = card.id;
    raise warning 'link card % (%) failed to draw three times in a row; due again on its next change',
      card.id, card.subject_kind;
  else
    update public.link_cards set claimed_at = null, draw_failures = card.draw_failures + 1
    where link_cards.id = card.id;
  end if;
end;
$$;

/**
 * link_card_worker_claim: the next cards to draw, with what each may show, and the files to delete.
 * New in S1-E18-61: the files of a card go at once when the uploaded cover on them may not show any more, a
 * file is named again in every call until Storage has deleted it, and each card says how often drawing it has
 * failed in a row.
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
    order by (link_cards.subject_kind in ('site', 'join', 'invite')) desc, link_cards.updated_at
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
        update public.link_cards set stale = false, claimed_at = null, draw_failures = 0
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

/**
 * link_card_worker_save: points link cards at their newly drawn files, keeping a replaced file 30
 * days, and lets go of the cards the worker couldn't draw ("failed": the drawing or the upload
 * failed; "released": the call had no time left). Inputs: items, a list of { card_id, version,
 * file_path, alt_text }, { card_id, version, undrawable: true }, { card_id, version, failed: true }
 * or { card_id, version, released: true }. Returns: { saved, unused: [file names the database
 * didn't take] }, which are written down for deletion too. New in S1-E18-61: it keeps which uploaded cover the
 * files show. Errors: invalid_parameter_value for a bad file name or alt text. Where it fits: called by the link-cards Edge Function with the service role key, never by visitors.
 */
create or replace function public.link_card_worker_save(items jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  item jsonb;
  card public.link_cards;
  new_file text;
  new_alt text;
  saved integer := 0;
  unused jsonb := '[]'::jsonb;
begin
  for item in select value from jsonb_array_elements(coalesce(items, '[]'::jsonb)) loop
    -- Step 1: a card the worker couldn't draw is only let go (LINKCARDS-V88).
    if coalesce((item ->> 'failed')::boolean, false) or coalesce((item ->> 'released')::boolean, false) then
      perform public.link_card_worker_release((item ->> 'card_id')::uuid,
                                              coalesce((item ->> 'failed')::boolean, false));
      continue;
    end if;
    -- Step 2: a well-formed file name and alt text (P07: every card has alt text). A card the
    -- worker can't draw (its words use letters the card fonts don't have, such as Arabic or
    -- Chinese) comes back as "undrawable": it keeps no file, so the page shows the colour square.
    if coalesce((item ->> 'undrawable')::boolean, false) then
      new_file := null;
      new_alt := null;
    else
      new_file := item ->> 'file_path';
      new_alt := btrim(coalesce(item ->> 'alt_text', ''));
      if new_file is null or new_file !~ '^[0-9a-f-]{36}\.png$' then
        raise exception 'Unknown file name.' using errcode = 'invalid_parameter_value';
      end if;
      if new_alt = '' or char_length(new_alt) > 300 then
        raise exception 'Alt text is needed, at most 300 characters.' using errcode = 'invalid_parameter_value';
      end if;
    end if;
    -- Step 3: only while the card still shows what the file was drawn from.
    select * into card from public.link_cards where link_cards.id = (item ->> 'card_id')::uuid for update;
    if not found or public.link_card_fingerprint(public.link_card_details(card.subject_kind, card.subject_id))
                    is distinct from item ->> 'version' then
      if new_file is not null then
        unused := unused || to_jsonb(new_file);
        perform public.link_card_queue_deletion(array[new_file]);
      end if;
      -- The details changed while it was drawn: let it go, so the next call draws the new ones.
      if found then
        update public.link_cards set claimed_at = null where link_cards.id = card.id;
      end if;
      continue;
    end if;
    -- S1-E18-61: the file before the replaced one leaves the card now. One that may show a writer's own
    -- cover goes at once, because nobody could find it later when that cover is taken down.
    if card.cover_path is not null and card.file_path is not null then
      perform public.link_card_queue_deletion(array[card.previous_file_path]);
    end if;
    -- Step 4: the new file; the one it replaces is kept 30 days for apps that cached it.
    update public.link_cards
    set file_path = new_file, alt_text = new_alt, drawn_version = item ->> 'version',
        -- S1-E18-61: which uploaded cover the files may show, so they can go when the cover goes. A card
        -- that can't be drawn keeps what it had, because its file before may still show the cover.
        cover_path = case when new_file is null then card.cover_path
          else public.link_card_details(card.subject_kind, card.subject_id) #>> '{cover,picture}' end,
        drawn_at = now(), stale = false, claimed_at = null, draw_failures = 0,
        previous_file_path = coalesce(card.file_path, card.previous_file_path),
        replaced_at = case when card.file_path is not null then now() else card.replaced_at end
    where link_cards.id = card.id;
    saved := saved + 1;
  end loop;
  return jsonb_build_object('saved', saved, 'unused', unused);
end;
$$;

/**
 * run_link_card_worker: calls the link-cards Edge Function when there is work for it, as in NEWLOOK-13b.
 * New in S1-E18-61: a file that waits to be deleted is work too, also when no card is due.
 * Takes nothing. Returns: true when it called. Internal; pg_cron every 2 minutes (run-link-card-worker).
 */
create or replace function public.run_link_card_worker()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  worker_url text;
  worker_key text;
  is_due boolean;
  is_running boolean;
begin
  -- Step 1: nothing to do without both secrets, without a due card or a file to delete, or while a batch
  -- runs (its cards were claimed moments ago; one the processor limit stopped stops counting after 90 s).
  select decrypted_secret into worker_url from vault.decrypted_secrets where name = 'link_card_worker_url';
  select decrypted_secret into worker_key from vault.decrypted_secrets where name = 'link_card_worker_key';
  select exists (select 1 from public.link_cards where link_cards.stale)
    or exists (select 1 from public.link_card_files_to_delete) into is_due;
  select exists (
    select 1 from public.link_cards where link_cards.claimed_at > now() - interval '90 seconds'
  ) into is_running;
  if coalesce(worker_url, '') = '' or coalesce(worker_key, '') = '' or not is_due or is_running then
    return false;
  end if;
  -- Step 2: one call; the function chains the rest. 30 s for its answer, which comes at once.
  perform net.http_post(
    url := worker_url,
    headers := jsonb_build_object('Authorization', 'Bearer ' || worker_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb,
    timeout_milliseconds := 30000);
  return true;
end;
$$;


/* ---------- 5. A cover that passes its check or is taken down ---------- */

/**
 * link_card_mark_cover_story: makes the link cards of the story that a cover picture belongs to due.
 * Input: the picture's check (picture_checks.id). Returns: nothing; another kind of picture changes nothing.
 * Who may use it: nobody from outside; the two triggers below and above call it.
 */
create function public.link_card_mark_cover_story(picture_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  cover_story_id uuid;
begin
  select picture_checks.story_id into cover_story_id from public.picture_checks
  where picture_checks.id = picture_id and picture_checks.bucket = 'covers';
  if cover_story_id is not null then
    perform public.link_card_mark('story', cover_story_id, false);
    perform public.link_card_mark_story_chapters(cover_story_id);
  end if;
end;
$$;
revoke execute on function public.link_card_mark_cover_story(uuid) from public, anon, authenticated;
comment on function public.link_card_mark_cover_story(uuid) is
  'Internal: makes the link cards of the story that a cover belongs to due (S1-E18-61).';

/**
 * link_card_mark_moderation_change: as in part 1, plus chapters, spaces and threads: hidden,
 * removed or restored by moderators, each loses or gets back its card on the next run.
 * New in S1-E18-61: a picture that is a story's cover makes the cards of that story due.
 * Internal: trigger link_card_on_moderation_change.
 */
create or replace function public.link_card_mark_moderation_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed public.moderated_items;
begin
  changed := coalesce(new, old);
  if changed.item_type = 'story' then
    perform public.link_card_mark('story', changed.item_id, false);
    perform public.link_card_mark_story_chapters(changed.item_id);
  elsif changed.item_type = 'profile' then
    perform public.link_card_mark('writer', changed.item_id, false);
  elsif changed.item_type = 'chapter' then
    perform public.link_card_mark('chapter', changed.item_id, false);
  elsif changed.item_type = 'space' then
    perform public.link_card_mark('space', changed.item_id, false);
    perform public.link_card_mark_space_threads(changed.item_id);
  elsif changed.item_type = 'picture' then
    -- S1-E18-61: the picture can be the cover that a story's link picture shows.
    perform public.link_card_mark_cover_story(changed.item_id);
  elsif changed.item_type = 'forum_thread' then
    perform public.link_card_mark('thread', changed.item_id, false);
  end if;
  return null;
end;
$$;

/**
 * link_card_mark_picture_change: a cover that passed its check, or that was taken down or deleted, makes the
 * link cards of its story due. Internal: trigger link_card_on_picture_change.
 */
create function public.link_card_mark_picture_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark_cover_story(new.id);
  return null;
end;
$$;
revoke execute on function public.link_card_mark_picture_change() from public, anon, authenticated;
comment on function public.link_card_mark_picture_change() is
  'Internal: a change of a cover''s check makes the link cards of its story due (S1-E18-61).';

create trigger link_card_on_picture_change
after insert or update of status, deleted_at on public.picture_checks
for each row when (new.bucket = 'covers') execute function public.link_card_mark_picture_change();


/* ---------- 6. Covers that were uploaded before ---------- */

insert into public.settings (key, value, is_public, description) values
  ('link_card_own_covers_start', jsonb_build_object('starts_at', now() + interval '30 minutes'), false,
   'When the job may begin that draws the link pictures of stories with an uploaded cover again. Written by the migration (S1-E18-61).');

/**
 * redraw_link_cards_with_own_covers: once, makes the link cards of stories with an uploaded cover due, so
 * that they show it. Takes nothing. Returns: how many cards it made due; 0 while it waits. An empty version
 * makes the worker draw a card again, also when the function of the release before drew it a moment ago.
 * Internal; pg_cron every 5 minutes, until it has run once. Then it removes itself from the schedule.
 */
create function public.redraw_link_cards_with_own_covers()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  marked integer;
begin
  -- Step 1: wait until the new Edge Function is out.
  if now() < (public.setting_value('link_card_own_covers_start') ->> 'starts_at')::timestamptz then
    return 0;
  end if;
  -- Step 2: every story with an uploaded cover and its chapters. There are few, so they go in one group.
  update public.link_cards set stale = true, drawn_version = null
  where (link_cards.subject_kind = 'story' and link_cards.subject_id in (
           select stories.id from public.stories where stories.cover_kind = 'upload'))
     or (link_cards.subject_kind = 'chapter' and link_cards.subject_id in (
           select chapters.id from public.chapters join public.stories on stories.id = chapters.story_id
           where stories.cover_kind = 'upload'));
  get diagnostics marked = row_count;
  -- Step 3: once is enough.
  perform cron.unschedule(job.jobname) from cron.job where job.jobname = 'redraw-link-cards-with-own-covers';
  return marked;
end;
$$;
revoke execute on function public.redraw_link_cards_with_own_covers() from public, anon, authenticated;
comment on function public.redraw_link_cards_with_own_covers() is
  'Internal: once, has the link pictures of stories with an uploaded cover drawn again, then removes its own job (S1-E18-61); pg_cron every 5 minutes.';

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('redraw-link-cards-with-own-covers', '*/5 * * * *',
  'select public.redraw_link_cards_with_own_covers()');
