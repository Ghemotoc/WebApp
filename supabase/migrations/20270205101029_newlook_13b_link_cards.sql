-- NEWLOOK-13b, part 1: link preview cards drawn once on each change (boards P01 to P07, handover
-- doc "New look: builder handover", bundle NEWLOOK-13b).
--
-- Why: a shared link shows a 1200 × 630 card (story, classic, writer) instead of a plain square in
-- the cover's colour. Drawing a card takes 30 to 50 ms of processor time, more than Cloudflare's
-- free plan allows a request, so Robert chose (11 Dec 2026, 07:01 UTC, decision card "Supabase,
-- on each change") that a Supabase Edge Function draws each card when its page changes and keeps
-- it as a file; the page only points to it.
--
-- What it adds:
--   link_cards                    one row a story or writer: the drawn file, its alt text and
--                                 whether it is due again (platform table, no user content)
--   link-cards bucket             public, PNG only, 600 KB at most (WhatsApp's limit, board P07)
--   link_card_mark()              triggers on stories, chapters, profiles and moderated_items
--                                 mark a card due
--   link_card_details()           what a card may show, by the P07 rules, or null for no card
--   link_card_worker_claim/save() the link-cards Edge Function's two calls (service role only)
--   run_link_card_worker()        pg_cron every 2 minutes: calls the function through pg_net
--   get_link_preview()            adds `card` (the file and its alt text) for a story's links
--   profile_search_head()         adds `card` for an open adult profile
--   storage_files_to_sweep()      also sweeps card files nothing points to (a replaced card's
--                                 file stays 30 days, because apps keep an old card a while)
--
-- Never on a card (board P07): a user ID (file names are random), chapter text, cover art of an
-- Adult story with sexual content, nudity or an Erotica genre (Robert, 11 Dec 2026: every other
-- story shows its cover), members under 18 or closed profiles, fast-moving numbers.

/* ---------- 1. The cards ---------- */

create table public.link_cards (
  id uuid primary key default gen_random_uuid(),
  -- What the card is for: a story (a classic is a story with an author) or a writer's profile.
  subject_kind text not null,
  subject_id uuid not null,
  -- The file in the link-cards bucket ("<random>.png") and its alt text; both null until drawn.
  file_path text,
  alt_text text,
  -- A fingerprint of the details the file was drawn from, so an unchanged card isn't drawn again.
  drawn_version text,
  drawn_at timestamptz,
  -- The file the last drawing replaced: kept 30 days while replaced_at is set, because apps keep
  -- a link's old card a while; a withdrawn card (replaced_at null) is deleted at once.
  previous_file_path text,
  replaced_at timestamptz,
  -- True when something changed and the card is due; claimed_at stops two runs drawing it twice.
  stale boolean not null default true,
  claimed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint link_cards_kind_known check (subject_kind in ('story', 'writer')),
  constraint link_cards_one_per_subject unique (subject_kind, subject_id),
  constraint link_cards_file_with_alt check ((file_path is null) = (alt_text is null)),
  constraint link_cards_file_name check (file_path is null or file_path ~ '^[0-9a-f-]{36}\.png$')
);

comment on table public.link_cards is
  'kind: platform. One link preview card a story or writer: the drawn file in the public link-cards bucket, its alt text and whether it is due again (NEWLOOK-13b). Never read by visitors directly: get_link_preview() and profile_search_head() give the file.';

create index link_cards_due_index on public.link_cards (updated_at) where stale;
-- run_link_card_worker() asks every 2 minutes whether a batch is running (a card claimed lately).
create index link_cards_claimed_index on public.link_cards (claimed_at) where claimed_at is not null;

create trigger link_cards_set_updated_at before update on public.link_cards
  for each row execute function public.set_updated_at();

alter table public.link_cards enable row level security;

-- Who: staff who may view the website area. Why: the cards are drawn for the website's links and
-- the table names a writer's profile ID, which is never public (architecture 1.6). Writes go
-- only through the functions below (security definer), so there is no write policy.
create policy link_cards_select_staff on public.link_cards
  for select to authenticated
  using ((select public.staff_may('website_cms', 'view')));

comment on policy link_cards_select_staff on public.link_cards is
  'Allows staff with the Website area to read the link cards; visitors and members read none (NEWLOOK-13b).';

grant select on public.link_cards to authenticated;

-- Public, so a chat app can fetch a card by its random name; PNG only, 600 KB at most (board P07:
-- WhatsApp shows no picture over 600 KB). Only the Edge Function writes, with the service role.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('link-cards', 'link-cards', true, 614400, array['image/png'])
on conflict (id) do nothing;

/* ---------- 2. Marking a card due ---------- */

/**
 * link_card_mark: marks one card due. A card that has no row yet gets one only when asked to
 * (create_row), so a profile that may not have a card doesn't fill the table.
 * Inputs: kind ('story' or 'writer'), subject (the story's or profile's ID), create_row.
 * Returns: nothing. Internal: the triggers below.
 */
create or replace function public.link_card_mark(kind text, subject uuid, create_row boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: an existing card is due again.
  update public.link_cards set stale = true
  where link_cards.subject_kind = kind and link_cards.subject_id = subject and not link_cards.stale;
  if found or not create_row then
    return;
  end if;
  -- Step 2: a first card, when the caller says one may exist.
  insert into public.link_cards (subject_kind, subject_id)
  values (kind, subject)
  on conflict on constraint link_cards_one_per_subject do nothing;
end;
$$;

comment on function public.link_card_mark(text, uuid, boolean) is
  'Internal: marks a link card due, adding its row when asked (NEWLOOK-13b).';
revoke all on function public.link_card_mark(text, uuid, boolean) from public, anon, authenticated;

/**
 * link_card_mark_story_change: after a story changes, its card and its writer's card are due
 * (the writer's card counts their stories). A story never published has no card yet.
 * Internal: trigger link_card_on_story_change.
 */
create or replace function public.link_card_mark_story_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('story', new.id, new.first_published_at is not null);
  perform public.link_card_mark('writer', new.user_id, new.first_published_at is not null);
  return null;
end;
$$;

revoke all on function public.link_card_mark_story_change() from public, anon, authenticated;

create trigger link_card_on_story_change
  after insert or update on public.stories
  for each row execute function public.link_card_mark_story_change();

/**
 * link_card_mark_chapter_change: a chapter published, unpublished, renamed or deleted changes
 * its story's chapter count. Internal: trigger link_card_on_chapter_change.
 */
create or replace function public.link_card_mark_chapter_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('story', new.story_id, false);
  perform public.link_card_mark('writer', new.user_id, false);
  return null;
end;
$$;

revoke all on function public.link_card_mark_chapter_change() from public, anon, authenticated;

create trigger link_card_on_chapter_change
  after insert or update of status, deleted_at, published_title on public.chapters
  for each row execute function public.link_card_mark_chapter_change();

/**
 * link_card_mark_profile_change: a changed name, headline, privacy choice or age changes the
 * writer's card, and the byline on each of their stories' cards. Internal: trigger
 * link_card_on_profile_change.
 */
create or replace function public.link_card_mark_profile_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.link_card_mark('writer', new.id, false);
  update public.link_cards set stale = true
  where link_cards.subject_kind = 'story' and not link_cards.stale
    and link_cards.subject_id in (select stories.id from public.stories where stories.user_id = new.id);
  return null;
end;
$$;

revoke all on function public.link_card_mark_profile_change() from public, anon, authenticated;

create trigger link_card_on_profile_change
  after update of handle, pen_name, headline, profile_visible_to, birth_date, birth_year, birth_month,
    age_check_result, deleted_at on public.profiles
  for each row execute function public.link_card_mark_profile_change();

/**
 * link_card_mark_moderation_change: a story or profile hidden, removed or restored by moderators
 * loses or gets back its card on the next run. Internal: trigger link_card_on_moderation_change.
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
  elsif changed.item_type = 'profile' then
    perform public.link_card_mark('writer', changed.item_id, false);
  end if;
  return null;
end;
$$;

revoke all on function public.link_card_mark_moderation_change() from public, anon, authenticated;

create trigger link_card_on_moderation_change
  after insert or update or delete on public.moderated_items
  for each row execute function public.link_card_mark_moderation_change();

/* ---------- 3. What a card may show ---------- */

/**
 * link_card_language: the language a card is drawn in. Only the open interface languages have
 * card words (src/locales/ro and en); any other language is drawn in English.
 * Inputs: a language code. Returns: 'ro' or 'en'. Internal.
 */
create or replace function public.link_card_language(language_code text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case when language_code = 'ro' then 'ro' else 'en' end;
$$;

revoke all on function public.link_card_language(text) from public, anon, authenticated;

/**
 * automatic_cover_background: the background colour of a story's automatic cover, worked out from
 * its ID exactly as the site draws it (automaticCoverFor() in src/components/covers/
 * automaticCover.ts: FNV-1a over the ID, 32 bits, seed 0, over the 7 automatic designs). The site
 * also draws an uploaded cover as the automatic one until uploads are drawn, so a link preview
 * card shows the same colour the reader saw (Robert, 11 Dec 2026: no more plain ink for these).
 * src/components/covers/automaticCoverColour.test.ts and pgTAP 498 check the same fixed IDs, so the
 * two copies can't drift apart unnoticed.
 * Inputs: the story's ID. Returns: 'ink', 'pink' or 'sky'. Internal: link_card_story_details().
 */
create or replace function public.automatic_cover_background(story_id uuid)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  id_text text := story_id::text;
  hash bigint := 2166136261;
  position_in_id integer;
  -- The 7 designs an automatic cover may use, in automaticDesignKeys' order, by background only:
  -- stripes ink, dots pink, grid sky, waves sky, starry ink, sparkles sky, twotone pink.
  backgrounds constant text[] := array['ink', 'pink', 'sky', 'sky', 'ink', 'sky', 'pink'];
begin
  -- Step 1: FNV-1a over the ID's characters, 32 bits, seed 0, as hashText() does in the app.
  for position_in_id in 1 .. length(id_text) loop
    hash := hash # ascii(substr(id_text, position_in_id, 1));
    hash := (hash * 16777619) % 4294967296;
  end loop;
  -- Step 2: the first choice over the list, as automaticDesignChoices() takes it.
  return backgrounds[(hash % 7) + 1];
end;
$$;

revoke all on function public.automatic_cover_background(uuid) from public, anon, authenticated;

/**
 * link_card_story_details: what a story's card shows (board P02, P03 classic), by the P07 rules.
 * Inputs: the story's ID.
 * Returns: { kind 'story' or 'classic', language, title, writer, blurb, rating, category_slug,
 *   genre, completion, chapter_count, year, opening, cover { kind, background, style, plain } }, or
 *   null when the story has no public preview (the same rules as get_link_preview()). opening is
 *   the start of a classic's first published chapter (public domain, read whole by visitors), null
 *   for a writer's story.
 * Never: a writer's chapter text, the user ID, a hidden title or cover (story_as_shown()).
 * Internal: link_card_details().
 */
create or replace function public.link_card_story_details(story_id uuid)
returns jsonb
language plpgsql
stable
security definer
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
    'writer', (select public.story_writer_name(story.id, profiles.handle, profiles.pen_name)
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
    -- Canvas Version 49 (Robert, 11 Dec 2026): a classic's card quotes its opening line, so the
    -- start of its first published chapter goes along; the drawing finds the first sentence.
    'opening', case when story.classic_author_id is not null then
      (select left(chapters.published_body, 1200) from public.chapters
       where chapters.story_id = story.id and chapters.status = 'published' and chapters.deleted_at is null
         and not public.is_moderated_away('chapter', chapters.id)
       order by chapters.position limit 1) end,
    'cover', jsonb_build_object(
      'kind', story.cover_kind,
      'background', case when story.cover_kind = 'drawn' then story.cover_background
                         else public.automatic_cover_background(story.id) end,
      'style', story.cover_style,
      'plain', story.rating = '18_plus' and (
        story.rating_reasons && array['sexual_content', 'nudity']::public.story_rating_reason[]
        or exists (select 1 from public.genres
                   where genres.slug = any(story.genre_slugs) and genres.minimum_rating = '18_plus'))));
end;
$$;

revoke all on function public.link_card_story_details(uuid) from public, anon, authenticated;

/**
 * link_card_writer_details: what a writer's card shows (board P03), by the P07 rules.
 * Inputs: the profile's ID.
 * Returns: { kind 'writer', language, name, line, story_count, chapter_count }, or null for a
 *   member under 18, a closed profile, an unknown name or one moderators hid
 *   (profile_is_searchable(), GROWTH-3). Never likes, reads or followers (fast-moving numbers).
 * Internal: link_card_details().
 */
create or replace function public.link_card_writer_details(person_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  shown_stories uuid[];
begin
  -- Step 1: only an adult whose profile is open to everyone.
  if not public.profile_is_searchable(person_id) then
    return null;
  end if;
  select * into person from public.profiles where profiles.id = person_id;
  -- Step 2: the stories a visitor sees on the profile: public, published, not a class's or a
  -- classic's, not moderated away.
  select coalesce(array_agg(stories.id), '{}') into shown_stories
  from public.stories
  where stories.user_id = person_id and stories.deleted_at is null
    and stories.first_published_at is not null and stories.visibility = 'public'
    and not stories.class_only and stories.classic_author_id is null
    and not public.is_moderated_away('story', stories.id);
  -- Step 3: the details.
  return jsonb_build_object(
    'kind', 'writer',
    'language', public.link_card_language(person.locale),
    'name', public.display_name(person.handle, person.pen_name),
    'line', nullif(btrim(person.headline), ''),
    'story_count', cardinality(shown_stories),
    'chapter_count', (select count(*) from public.chapters
                      where chapters.story_id = any (shown_stories) and chapters.status = 'published'
                        and chapters.deleted_at is null));
end;
$$;

revoke all on function public.link_card_writer_details(uuid) from public, anon, authenticated;

/**
 * link_card_details: what a card shows now, or null when its subject may have no card.
 * Inputs: kind and subject, as in link_cards. Internal: the worker's claim and save.
 */
create or replace function public.link_card_details(kind text, subject uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case kind
    when 'story' then public.link_card_story_details(subject)
    when 'writer' then public.link_card_writer_details(subject)
  end;
$$;

revoke all on function public.link_card_details(text, uuid) from public, anon, authenticated;

/* ---------- 4. The worker's calls ---------- */

/**
 * link_card_worker_claim: the cards due for drawing, with what each may show.
 * A due card whose details no longer allow one (a story deleted or hidden, a profile closed or
 * turned under 18) is withdrawn here: its file goes in `withdrawn` for the worker to delete at
 * once. A due card whose details didn't change since its file was drawn is simply marked done.
 * Inputs: batch_size (1 to 50, default 25).
 * Returns: { "due": [{ "card_id", "version", "details" }], "withdrawn": ["<file>", …] }.
 * Errors: none. Where it fits: the link-cards Edge Function, every 2 minutes while cards are due;
 * service role only (the function holds the key; nobody else calls it).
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
  withdrawn jsonb := '[]'::jsonb;
begin
  for card in
    select * from public.link_cards
    where link_cards.stale
      and (link_cards.claimed_at is null or link_cards.claimed_at < now() - interval '5 minutes')
    order by link_cards.updated_at
    limit least(greatest(coalesce(batch_size, 25), 1), 50)
    for update skip locked
  loop
    details := public.link_card_details(card.subject_kind, card.subject_id);
    -- Step 1: no card allowed any more: forget the file now (no 30-day grace) and say which.
    if details is null then
      if card.file_path is not null then
        withdrawn := withdrawn || to_jsonb(card.file_path);
      end if;
      update public.link_cards
      set file_path = null, alt_text = null, drawn_version = null, stale = false, claimed_at = null,
          previous_file_path = coalesce(card.file_path, card.previous_file_path),
          replaced_at = case when card.file_path is null then card.replaced_at end
      where link_cards.id = card.id;
      continue;
    end if;
    version := md5(details::text);
    -- Step 2: drawn (or found undrawable) from the same details already: nothing to draw.
    if card.drawn_version = version then
      update public.link_cards set stale = false, claimed_at = null where link_cards.id = card.id;
      continue;
    end if;
    -- Step 3: due for drawing.
    update public.link_cards set claimed_at = now() where link_cards.id = card.id;
    due := due || jsonb_build_object('card_id', card.id, 'version', version, 'details', details);
  end loop;
  return jsonb_build_object('due', due, 'withdrawn', withdrawn);
end;
$$;

comment on function public.link_card_worker_claim(integer) is
  'The link cards due for drawing with what each may show, and the files of withdrawn cards; service role only (NEWLOOK-13b).';
revoke all on function public.link_card_worker_claim(integer) from public, anon, authenticated;
grant execute on function public.link_card_worker_claim(integer) to service_role;

/**
 * link_card_worker_save: points each card at the file just drawn for it. A card whose details
 * changed while it was drawn keeps its old file and stays due; the new file is then unused.
 * Inputs: items: [{ "card_id", "version", "file_path" ("<uuid>.png"), "alt_text" }, …], or
 *   [{ "card_id", "version", "undrawable": true }] for a card whose letters the fonts lack.
 * Returns: { "saved": n, "unused": ["<file>", …] } so the worker deletes the files it drew for
 *   nothing.
 * Errors: invalid_parameter_value for a file name that isn't "<uuid>.png" or alt text that is
 *   empty or over 300 characters. Where it fits: the link-cards Edge Function, after uploading.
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
    -- Step 1: a well-formed file name and alt text (P07: every card has alt text). A card the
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
    -- Step 2: only while the card still shows what the file was drawn from.
    select * into card from public.link_cards where link_cards.id = (item ->> 'card_id')::uuid for update;
    if not found or md5(coalesce(public.link_card_details(card.subject_kind, card.subject_id)::text, ''))
                    <> item ->> 'version' then
      if new_file is not null then
        unused := unused || to_jsonb(new_file);
      end if;
      continue;
    end if;
    -- Step 3: the new file; the one it replaces is kept 30 days for apps that cached it.
    update public.link_cards
    set file_path = new_file, alt_text = new_alt, drawn_version = item ->> 'version',
        drawn_at = now(), stale = false, claimed_at = null,
        previous_file_path = coalesce(card.file_path, card.previous_file_path),
        replaced_at = case when card.file_path is not null then now() else card.replaced_at end
    where link_cards.id = card.id;
    saved := saved + 1;
  end loop;
  return jsonb_build_object('saved', saved, 'unused', unused);
end;
$$;

comment on function public.link_card_worker_save(jsonb) is
  'Points link cards at their newly drawn files, keeping a replaced file 30 days; service role only (NEWLOOK-13b).';
revoke all on function public.link_card_worker_save(jsonb) from public, anon, authenticated;
grant execute on function public.link_card_worker_save(jsonb) to service_role;

/**
 * run_link_card_worker: asks the link-cards Edge Function to draw the cards that are due, through
 * pg_net, with the Vault secrets link_card_worker_url and link_card_worker_key (the function holds
 * the same key as LINK_CARD_WORKER_KEY). Does nothing while either secret is unset (locally and
 * in CI), when no card is due, or while a batch is running (a card claimed in the last 90
 * seconds). It sends ONE call: the function answers at once and draws afterwards, then calls
 * itself for the next batch while batches come back full, so batches run one after another
 * (Mac job BS: several calls at once hit the processor limit, and pg_net's default 5 s wait ran
 * out). Returns: true when a call was sent. Internal: pg_cron, every 2 minutes, so a card is
 * ready within a few minutes of a change.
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
  -- Step 1: nothing to do without both secrets, without a due card, or while a batch runs (its
  -- cards were claimed moments ago; a batch the processor limit stopped stops counting after 90 s).
  select decrypted_secret into worker_url from vault.decrypted_secrets where name = 'link_card_worker_url';
  select decrypted_secret into worker_key from vault.decrypted_secrets where name = 'link_card_worker_key';
  select exists (select 1 from public.link_cards where link_cards.stale) into is_due;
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

comment on function public.run_link_card_worker() is
  'Internal: calls the link-cards Edge Function through pg_net when cards are due and no batch is running; the function chains its batches one after another (NEWLOOK-13b); pg_cron every 2 minutes.';
revoke all on function public.run_link_card_worker() from public, anon, authenticated;

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('run-link-card-worker', '*/2 * * * *', 'select public.run_link_card_worker()');

/* ---------- 5. Pointing pages at their cards ---------- */

/**
 * link_card_of: a drawn card's file and alt text, for a page's share tags.
 * Inputs: kind and subject. Returns: { path, alt } or null while none is drawn. Internal:
 * get_link_preview() and profile_search_head(), which have already checked the subject is public.
 */
create or replace function public.link_card_of(kind text, subject uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('path', link_cards.file_path, 'alt', link_cards.alt_text)
  from public.link_cards
  where link_cards.subject_kind = kind and link_cards.subject_id = subject
    and link_cards.file_path is not null;
$$;

revoke all on function public.link_card_of(text, uuid) from public, anon, authenticated;

/**
 * get_link_preview: as in CALM-9s, plus `card`: the story's drawn link card ({ path, alt } in the
 * link-cards bucket) or null while none is drawn (NEWLOOK-13b). Never the user ID, an age, a real
 * name or chapter text.
 * Who calls it: server/link-preview.ts (shared links and search engines) and the app's story page
 * and reader (src/features/reading/api/storyStatement.ts).
 */
create or replace function public.get_link_preview(story_slug text, chapter_code text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', story.rating,
    'language_code', story.language_code,
    'hides_text', story.rating in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    'is_listed', story.visibility = 'public',
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end)
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- NEWLOOK-13b: the drawn card, once the link-cards function has drawn it.
    'card', public.link_card_of('story', story.id));
end;
$$;
comment on function public.get_link_preview(text, text) is
  'S1-E4-04, S1-E11-36, CALM-9s, NEWLOOK-13b: a story''s public details and drawn link card for link previews, search tags and the story footer, the same for every rating; never the user ID, an age or chapter text.';

/**
 * profile_search_head: as in GROWTH-3, plus `card`: the drawn writer card ({ path, alt }) for an
 * adult whose profile is open to everyone, null otherwise or while none is drawn (NEWLOOK-13b).
 * Who calls it: server/profile-head.ts.
 */
create or replace function public.profile_search_head(wanted_handle text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  person public.profiles;
  is_open boolean;
  is_searchable boolean;
begin
  -- Step 1: the live profile behind the username; none, or one a moderator hid, has no head.
  select * into person from public.profile_for_handle(wanted_handle);
  if not found or public.is_moderated_away('profile', person.id) then
    return null;
  end if;
  -- Step 2: the bio only when its owner shows the whole profile to everyone (S1-E13-01).
  is_open := public.profile_audience_of(person) = 'everyone';
  is_searchable := public.profile_is_searchable(person.id);
  -- Step 3: the answer; indexable and with a card only for an adult (profile_is_searchable()).
  return jsonb_build_object(
    'display_name', public.display_name(person.handle, person.pen_name),
    'bio', case when is_open then coalesce(person.bio, '') else '' end,
    'indexable', is_searchable,
    'card', case when is_searchable then public.link_card_of('writer', person.id) end);
end;
$$;

comment on function public.profile_search_head(text) is
  'A profile''s name, open bio, whether search engines may index it and its drawn link card, for the page head (GROWTH-3, NEWLOOK-13b).';

/* ---------- 6. Old files ---------- */

/**
 * storage_files_to_sweep: as in ADMIN-2e2b, plus link card files nothing points to: a withdrawn
 * card's file, an unused drawing and a replaced card's file 30 days after it was replaced
 * (setting link_card_keep_days), because chat apps keep a link's old card a while (NEWLOOK-13b).
 */
create or replace function public.storage_files_to_sweep(max_files integer default 500)
returns table (bucket_id text, name text)
language sql
stable
security definer
set search_path = ''
as $$
  select objects.bucket_id, objects.name from storage.objects
  where (
      objects.created_at < now() - make_interval(hours => public.keep_setting('storage_sweep_grace_hours', 24))
      and (
        (objects.bucket_id in ('covers', 'avatars', 'chapter-images', 'atlas-images')
          and not exists (select 1 from public.picture_checks
                          where picture_checks.bucket = objects.bucket_id
                            and picture_checks.path = objects.name))
        or (objects.bucket_id = 'exports'
          and not exists (select 1 from public.exports
                          where exports.file_name = objects.name
                            and (exports.state = 'building'
                                 or (exports.state = 'ready' and exports.expires_at > now()))))
        or (objects.bucket_id = 'teacher-proofs'
          and not exists (select 1 from public.teacher_checks
                          where teacher_checks.proof_path = objects.name
                            and teacher_checks.decided_at is null))
        -- NEWLOOK-13b: a card file no card shows, past its 30 days if it was replaced.
        or (objects.bucket_id = 'link-cards'
          and not exists (select 1 from public.link_cards where link_cards.file_path = objects.name)
          and not exists (select 1 from public.link_cards
                          where link_cards.previous_file_path = objects.name
                            and link_cards.replaced_at > now() - make_interval(
                              days => public.keep_setting('link_card_keep_days', 30))))))
    -- A suspected abuse image goes at once, whatever its age (ADMIN-2e2b).
    or exists (select 1 from public.picture_checks
               join public.abuse_image_evidence on abuse_image_evidence.picture_id = picture_checks.id
               where picture_checks.bucket = objects.bucket_id and picture_checks.path = objects.name)
  order by objects.created_at
  limit least(greatest(max_files, 1), 1000);
$$;

/* ---------- 7. The cards that exist today ---------- */

-- Every story with a public preview and every open adult profile gets a card, due at once; the
-- worker draws them a batch at a time once its Vault secrets are set.
insert into public.link_cards (subject_kind, subject_id)
select 'story', stories.id from public.stories
where stories.deleted_at is null and stories.first_published_at is not null
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select 'writer', profiles.id from public.profiles
where public.profile_is_searchable(profiles.id)
on conflict on constraint link_cards_one_per_subject do nothing;
