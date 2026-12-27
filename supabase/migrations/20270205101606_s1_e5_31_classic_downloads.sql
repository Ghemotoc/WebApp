/*
 * S1-E5-31, database part: which classics a reader may download, and with which publisher's words.
 *
 * Robert, 26 Dec 2026, 10:03 UTC: readers download a classic as EPUB or PDF, only once the book is
 * repaired and checked. The rules about rights are Laura's (LEGAL, 26 Dec 2026). The answer is "no"
 * unless every rule says yes, and the database gives it, not the button.
 *
 * What it adds:
 * 1. The switch `classic_downloads`, off.
 * 2. classic_download_sources: the places our texts come from, and what each one allows.
 * 3. classic_download_checks: the books that passed the word-for-word check (S1-E5-25), one row each.
 * 4. The rules: classic_download_rights_problem() for the rights and classic_download_is_checked()
 *    for the check.
 * 5. classic_download(): the one answer for one book and one reader.
 * 6. For the loader only: set_classic_download_check() and count_classic_downloads().
 *
 * No book table changes: the two new tables have no foreign key to stories, because adding one locks
 * that table for a moment. A row of a deleted book does nothing: every answer starts from the live book.
 *
 * Flow: the classics loader -> set_classic_download_check() -> classic_download_checks;
 * the story page -> classic_download(). Tested in: supabase/tests/database/706-classic-downloads.test.sql.
 */

/* ---------- 1. The switch ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('classic_downloads', false, true,
   'While on, readers can download a classic that passed the word-for-word check, as EPUB or PDF (S1-E5-31). Turn it on only once Laura (LEGAL) has said yes to the list of sources.')
on conflict (key) do nothing;

/* ---------- 2. The sources ---------- */

create table public.classic_download_sources (
  id uuid primary key default gen_random_uuid(),
  -- The site, without "www": "wikisource.org" also stands for "ro.wikisource.org".
  host text not null,
  -- The first part of the path, for a site that holds many sources ("cost-eltec"); empty for all of it.
  path_start text not null default '',
  -- Which words the publisher's page uses (Laura's texts A to D), or 'none': no download.
  page_text text not null,
  licence_name text,
  licence_url text,
  -- What a person must confirm for each single book of this source before it may be downloaded.
  needs_confirmation text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint classic_download_sources_once unique (host, path_start),
  constraint classic_download_sources_host_shape check (host ~ '^[a-z0-9-]+(\.[a-z0-9-]+)+$'),
  constraint classic_download_sources_path_shape check (path_start = lower(path_start) and path_start !~ '^/|/$'),
  constraint classic_download_sources_page_text_known
    check (page_text in ('free_source', 'cc_by_sa', 'cc_by', 'unnamed', 'none')),
  constraint classic_download_sources_licence_when_shared check (
    (page_text in ('cc_by_sa', 'cc_by')) = (licence_name is not null and licence_url is not null)),
  constraint classic_download_sources_confirmation_known
    check (needs_confirmation in ('public_domain_edition', 'licence_read'))
);
comment on table public.classic_download_sources is
  'kind: platform. The places classics come from and what each allows in a download; a source that isn''t here allows none (S1-E5-31; Laura, 26 Dec 2026).';
comment on column public.classic_download_sources.page_text is
  'The words of the publisher''s page: free_source (A), cc_by_sa (B), cc_by (C), unnamed (D: the source is never named in the file) or none (no download).';
comment on column public.classic_download_sources.needs_confirmation is
  'What must be confirmed for each book (classic_download_checks.confirmed_rights) before this source counts; null for nothing.';

create trigger classic_download_sources_set_updated_at
  before update on public.classic_download_sources
  for each row execute function public.set_updated_at();

alter table public.classic_download_sources enable row level security;
grant select on public.classic_download_sources to authenticated;
-- Staff who see the Classics area read the list. Nobody writes it: a change is a new migration.
create policy classic_download_sources_select_staff
  on public.classic_download_sources for select to authenticated
  using ((select public.staff_may('classics', 'view')));
comment on policy classic_download_sources_select_staff on public.classic_download_sources is
  'Allows staff with the Classics area to read which sources allow a download (S1-E5-31).';

-- Laura's list of 26 Dec 2026. Several sources sit on GitHub, so the path counts there.
insert into public.classic_download_sources
  (host, path_start, page_text, licence_name, licence_url, needs_confirmation) values
  ('wikisource.org', '', 'cc_by_sa', 'CC BY-SA 4.0', 'https://creativecommons.org/licenses/by-sa/4.0/', null),
  ('wikipedia.org', '', 'cc_by_sa', 'CC BY-SA 4.0', 'https://creativecommons.org/licenses/by-sa/4.0/', null),
  -- Its licence asks that a file never carries its name, so the file doesn't name the source.
  ('gutenberg.org', '', 'unnamed', null, null, null),
  ('gutenberg.net.au', '', 'unnamed', null, null, null),
  ('standardebooks.org', '', 'free_source', null, null, null),
  ('github.com', 'suttacentral/bilara-data', 'free_source', null, null, null),
  ('zeno.org', '', 'free_source', null, null, null),
  ('runeberg.org', '', 'free_source', null, null, null),
  ('kalliope.org', '', 'free_source', null, null, null),
  ('wolnelektury.pl', '', 'free_source', null, null, null),
  ('aozora.gr.jp', '', 'free_source', null, null, null),
  ('ilibrary.ru', '', 'free_source', null, null, null),
  ('archive.org', '', 'free_source', null, null, null),
  -- Only a Bible version that eBible marks as public domain.
  ('ebible.org', '', 'free_source', null, null, 'public_domain_edition'),
  ('raw.githubusercontent.com', 'biblenlp/ebible', 'free_source', null, null, 'public_domain_edition'),
  -- Only after someone read the licence of that text.
  ('github.com', 'cost-eltec', 'cc_by', 'CC BY 4.0', 'https://creativecommons.org/licenses/by/4.0/', 'licence_read'),
  -- Their terms limit commercial use, or nobody has read their licence yet.
  ('dbnl.org', '', 'none', null, null, null),
  ('gallica.bnf.fr', '', 'none', null, null, null),
  ('cervantesvirtual.com', '', 'none', null, null, null),
  ('github.com', 'shabados/database', 'none', null, null, null);

/* ---------- 3. The checked books ---------- */

create table public.classic_download_checks (
  -- The book. No foreign key on purpose (see the header).
  story_id uuid primary key,
  -- The text that was checked: classic_text_fingerprint() at that moment.
  text_fingerprint text not null,
  -- The state of the chapters at that same moment: classic_text_stamp().
  text_stamp text not null,
  is_allowed boolean not null default false,
  refusal_reason text,
  -- Facts a person confirmed for this one book, where the details in classic_works can't say it.
  confirmed_rights text[] not null default '{}',
  checked_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint classic_download_checks_reason_when_refused check (is_allowed = (refusal_reason is null)),
  constraint classic_download_checks_reason_known check (refusal_reason in
    ('source', 'modern_anthem', 'historical_note', 'translator_unclear', 'text_fault', 'other')),
  constraint classic_download_checks_confirmed_known check (confirmed_rights <@ array[
    'public_domain_edition', 'licence_read', 'ancient_work', 'old_edition', 'free_where_readable',
    'translator_rights_ended'])
);
comment on table public.classic_download_checks is
  'kind: platform. The classics that passed the word-for-word check, one row a book; no row means no download (S1-E5-31). Written only by the loader, through set_classic_download_check().';
comment on column public.classic_download_checks.confirmed_rights is
  'What a person confirmed for this book: public_domain_edition (eBible marks this version), licence_read (its licence was read), ancient_work (ancient or medieval, no year known), old_edition (nobody is named and the printed edition is 100 years old or more), free_where_readable (a checked country list hides it wherever it isn''t free), translator_rights_ended (an unnamed translator''s rights have run out).';

create trigger classic_download_checks_set_updated_at
  before update on public.classic_download_checks
  for each row execute function public.set_updated_at();

alter table public.classic_download_checks enable row level security;
grant select on public.classic_download_checks to authenticated;
-- Staff who see the Classics area read the checks. Nobody else reads them and nobody writes here.
create policy classic_download_checks_select_staff
  on public.classic_download_checks for select to authenticated
  using ((select public.staff_may('classics', 'view')));
comment on policy classic_download_checks_select_staff on public.classic_download_checks is
  'Allows staff with the Classics area to read which classics passed the check (S1-E5-31).';

/* ---------- 4. Has the checked text changed? ---------- */

/*
 * classic_text_fingerprint(): one hash over the whole published text of a book.
 *
 * Input: the book. Returns: 64 hex characters, or null without a published chapter. Errors: none.
 * The recipe, the same in scripts/classics/word-check.py: one line a chapter, "<position>:<md5>",
 * where the md5 is over the published title, a line feed and the published text in UTF-8; the lines
 * in order of position, joined by a line feed; then SHA-256. So the checker works it out from the
 * md5s it compared itself, and a text that changed since then has another fingerprint.
 * It reads the full text, so only set_classic_download_check() calls it, once a book.
 */
create function public.classic_text_fingerprint(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select encode(sha256(convert_to(string_agg(
      chapters.position || ':' || md5(coalesce(chapters.published_title, '') || chr(10)
        || coalesce(chapters.published_body, '')),
      chr(10) order by chapters.position, chapters.id), 'UTF8')), 'hex')
  from public.chapters
  where chapters.story_id = target_story_id and chapters.status = 'published' and chapters.deleted_at is null;
$$;
comment on function public.classic_text_fingerprint(uuid) is
  'Loader only: one hash over the published titles and texts of a book, in order (S1-E5-31).';
revoke execute on function public.classic_text_fingerprint(uuid) from public, anon, authenticated;

/*
 * classic_text_stamp(): a quick hash that changes whenever a chapter of the book changes.
 *
 * Input: the book. Returns: 64 hex characters, or null without a published chapter. Errors: none.
 * It reads no text: a trigger moves updated_at at every change of a chapter (Quinn, 26 Dec 2026).
 * The list of characters sits on the book and is in the file, so it counts too.
 */
create function public.classic_text_stamp(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select encode(sha256(convert_to(string_agg(
      chapters.id || ':' || chapters.position || ':' || extract(epoch from chapters.updated_at),
      chr(10) order by chapters.position, chapters.id)
      || chr(10) || (select md5(stories.play_cast::text) from public.stories where stories.id = target_story_id),
    'UTF8')), 'hex')
  from public.chapters
  where chapters.story_id = target_story_id and chapters.status = 'published' and chapters.deleted_at is null;
$$;
comment on function public.classic_text_stamp(uuid) is
  'Internal: a hash that changes with every change of a published chapter or the cast, without reading the text (S1-E5-31).';
revoke execute on function public.classic_text_stamp(uuid) from public, anon, authenticated;

/*
 * classic_download_is_checked(): did this book pass the check, and is it still the same text?
 *
 * Input: the book. Returns: true or false. Errors: none. Flow: classic_download().
 */
create function public.classic_download_is_checked(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.classic_download_checks as checks
    where checks.story_id = target_story_id and checks.is_allowed
      -- "The same" or "not the same", never "newer than": a clock can't be trusted here.
      and checks.text_stamp = public.classic_text_stamp(target_story_id));
$$;
comment on function public.classic_download_is_checked(uuid) is
  'Internal: true while a book passed the word-for-word check and its text hasn''t changed since (S1-E5-31).';
revoke execute on function public.classic_download_is_checked(uuid) from public, anon, authenticated;

/* ---------- 5. Laura's rules about rights ---------- */

/*
 * classic_download_source_id(): the line of the list that a source address belongs to.
 *
 * Input: classic_works.source_url. Returns: the id of the row, or null for a source that isn't on the list.
 * Errors: none. Flow: classic_download_rights_problem(), classic_download().
 */
create function public.classic_download_source_id(source_url text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  -- Step 1: the address in two parts, the site and the path, without the "?" and "#" parts.
  with address as (
    select lower(substring(source_url from '^https://([^/?#:@]+)(?:[/?#]|$)')) as host,
      lower(coalesce(substring(source_url from '^https://[^/?#]+/([^?#]*)'), '')) as path
  )
  -- Step 2: the site itself or a part of it ("ro.wikisource.org"), and whole steps of the path.
  -- The longest path wins, so one folder can differ from the rest of its site.
  select sources.id from public.classic_download_sources as sources, address
  where (address.host = sources.host or right(address.host, length(sources.host) + 1) = '.' || sources.host)
    and (sources.path_start = '' or starts_with(address.path || '/', sources.path_start || '/'))
  order by length(sources.path_start) desc, length(sources.host) desc
  limit 1;
$$;
comment on function public.classic_download_source_id(text) is
  'Internal: the line of classic_download_sources for a source address, by site and path, or null (S1-E5-31).';
revoke execute on function public.classic_download_source_id(text) from public, anon, authenticated;

/*
 * classic_writer_download_problem(): are the writer's rights clear enough for a file?
 *
 * Inputs: the book, what was confirmed for it and the year of today.
 * Returns: null for yes, else 'writer' or 'old_text'. Errors: none.
 * The years move by themselves every 1 January: 70 full years after a death, and a text of an
 * unknown writer first published 100 years ago or more (Laura, 26 Dec 2026).
 * Flow: classic_download_rights_problem().
 */
create function public.classic_writer_download_problem(
  target_story_id uuid, confirmed text[], this_year integer)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    -- A checked country list hides the book wherever it isn't free, so readable is enough.
    when 'free_where_readable' = any (confirmed) then null
    -- One known writer: dead for 70 full years. No year of death means alive or unknown to us.
    when not author.is_collection then
      case when author.died_year <= this_year - 71 then null else 'writer' end
    -- "Traditional", "Anonymous": old enough, and a known editor or an edition as old.
    when not (coalesce(works.first_published_year <= this_year - 100, false)
              or 'ancient_work' = any (confirmed)) then 'old_text'
    when works.translator_name is null and not 'old_edition' = any (confirmed) then 'old_text'
  end
  from public.stories
  join public.classic_works as works on works.story_id = stories.id
  join public.classic_authors as author on author.id = stories.classic_author_id
  where stories.id = target_story_id;
$$;
comment on function public.classic_writer_download_problem(uuid, text[], integer) is
  'Internal: null when the writer''s rights have clearly run out, else what is unclear (S1-E5-31; Laura, 26 Dec 2026).';
revoke execute on function public.classic_writer_download_problem(uuid, text[], integer)
  from public, anon, authenticated;

/*
 * classic_translator_download_problem(): are the translator's rights clear enough for a file?
 *
 * Inputs: the book, what was confirmed for it and the year of today.
 * Returns: null for yes, else 'translation' or 'translator'. Errors: none.
 * A licence or a translation made for the platform is a "no" for now: each needs its own words on
 * the publisher's page, which Laura writes when the first such book exists.
 * Flow: classic_download_rights_problem().
 */
create function public.classic_translator_download_problem(
  target_story_id uuid, confirmed text[], this_year integer)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when works.translation_rights in ('signed_licence', 'made_for_platform') then 'translation'
    when works.original_language is distinct from stories.language_code
         and works.translation_rights is distinct from 'public_domain' then 'translation'
    when 'free_where_readable' = any (confirmed) then null
    -- Everyone named as translator, collector or editor has been dead for 70 full years.
    when works.translator_name is not null then
      case when works.translator_died_year <= this_year - 71 then null else 'translator' end
    -- A translation that names nobody: we can't work it out, so a person confirms it.
    when works.original_language is distinct from stories.language_code
         and not 'translator_rights_ended' = any (confirmed) then 'translator'
  end
  from public.stories
  join public.classic_works as works on works.story_id = stories.id
  where stories.id = target_story_id;
$$;
comment on function public.classic_translator_download_problem(uuid, text[], integer) is
  'Internal: null when the translator''s rights have clearly run out or there is no translator, else what is unclear (S1-E5-31; Laura, 26 Dec 2026).';
revoke execute on function public.classic_translator_download_problem(uuid, text[], integer)
  from public, anon, authenticated;

/*
 * classic_download_rights_problem(): why a book may not be downloaded, whoever asks.
 *
 * Inputs: the book, and the day (today in Romania, like the lists of 1 January; tests give another).
 * Returns: null when the rights are clear, else one word: not_a_classic, historical_note, source,
 * source_unconfirmed, writer, old_text, translation or translator. Errors: none.
 * Flow: classic_download() and count_classic_downloads().
 */
create function public.classic_download_rights_problem(
  target_story_id uuid, on_day date default (now() at time zone 'Europe/Bucharest')::date)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  works public.classic_works;
  source public.classic_download_sources;
  confirmed text[];
  this_year integer := extract(year from on_day)::integer;
begin
  -- Step 1: a live classic with its details. A member's story has neither.
  select * into story from public.stories where stories.id = target_story_id and stories.deleted_at is null;
  select * into works from public.classic_works where classic_works.story_id = story.id;
  if works.story_id is null or story.classic_author_id is null then
    return 'not_a_classic';
  end if;
  confirmed := coalesce((select checks.confirmed_rights from public.classic_download_checks as checks
                         where checks.story_id = story.id), '{}');
  -- Step 2: a file would leave the historical document's gate and notes behind.
  if story.context_note is not null then
    return 'historical_note';
  end if;
  -- Step 3: the source is on the list and allows it.
  select * into source from public.classic_download_sources as sources
  where sources.id = public.classic_download_source_id(works.source_url);
  if source.id is null or source.page_text = 'none' then
    return 'source';
  end if;
  if source.needs_confirmation is not null and not source.needs_confirmation = any (confirmed) then
    return 'source_unconfirmed';
  end if;
  -- Step 4: the people behind the text.
  return coalesce(
    public.classic_writer_download_problem(story.id, confirmed, this_year),
    public.classic_translator_download_problem(story.id, confirmed, this_year));
end;
$$;
comment on function public.classic_download_rights_problem(uuid, date) is
  'Internal: null when a classic''s rights allow a download on that day, else one word for what is in the way (S1-E5-31; Laura, 26 Dec 2026).';
revoke execute on function public.classic_download_rights_problem(uuid, date) from public, anon, authenticated;

/* ---------- 6. The answer for a reader ---------- */

/*
 * classic_book_is_whole_here(): may this reader open every published chapter of the book?
 *
 * Input: the book, which the reader may open. Returns: false when staff hid a chapter, a chapter has
 * a higher rating than this reader may open, or a translation lost its original: then there is no
 * file, never half a book. Errors: none. Flow: classic_download().
 */
create function public.classic_book_is_whole_here(target_story_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  -- Only a chapter with one of these three marks can be closed, so only those are asked about.
  select not exists (
    select 1 from public.chapters
    where chapters.story_id = target_story_id and chapters.status = 'published' and chapters.deleted_at is null
      and (chapters.own_rating is not null or chapters.translation_of_chapter_id is not null
        or exists (select 1 from public.moderated_items
                   where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
                     and moderated_items.restored_at is null))
      and not public.chapter_is_readable(chapters.id));
$$;
comment on function public.classic_book_is_whole_here(uuid) is
  'Internal: true when the reader may open every published chapter of a book they may open (S1-E5-31).';
revoke execute on function public.classic_book_is_whole_here(uuid) from public, anon, authenticated;

/*
 * classic_download(): may this reader download this classic, and what does the publisher's page say?
 *
 * Input: the book's address. Returns: null for "no", without a reason, else the facts of the
 * publisher's page: page_text (which of Laura's texts), the source and its link and licence, the
 * writer, the translator, the original language and the first year. For page_text 'unnamed' the
 * source isn't given at all, so it can't get into a file. `version` changes with the text: the
 * file maker asks again at the end and keeps no file when it differs.
 * Errors: none. The chapters come from get_chapter(), which asks the Adult and mature questions.
 * Flow: the Download button on the story page, and the file maker at the start and at the end.
 */
create function public.classic_download(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story public.stories;
  works public.classic_works;
  source public.classic_download_sources;
begin
  -- Step 1: the switch, then the book as this reader may open it now: country, age, blocks, hidden.
  if not public.is_feature_enabled('classic_downloads') then
    return null;
  end if;
  select * into story from public.reader_visible_story(story_slug);
  if not found or story.classic_author_id is null or story.visibility <> 'public' then
    return null;
  end if;
  -- Step 2: the check, the rights, and every chapter open to this reader.
  if not public.classic_download_is_checked(story.id)
     or public.classic_download_rights_problem(story.id) is not null
     or not public.classic_book_is_whole_here(story.id) then
    return null;
  end if;
  -- Step 3: the facts.
  select * into works from public.classic_works where classic_works.story_id = story.id;
  select * into source from public.classic_download_sources as sources
  where sources.id = public.classic_download_source_id(works.source_url);
  return jsonb_build_object(
    'version', public.classic_text_stamp(story.id),
    'page_text', source.page_text,
    'source_title', case when source.page_text <> 'unnamed' then works.source_title end,
    'source_url', case when source.page_text <> 'unnamed' then works.source_url end,
    'licence_name', source.licence_name,
    'licence_url', source.licence_url,
    'author', (select jsonb_build_object('name', classic_authors.name, 'is_collection', classic_authors.is_collection)
               from public.classic_authors where classic_authors.id = story.classic_author_id),
    'is_translation', works.original_language is distinct from story.language_code,
    'original_language', works.original_language,
    'translator_name', works.translator_name,
    'first_published_year', works.first_published_year);
end;
$$;
comment on function public.classic_download(text) is
  'The facts for a classic''s download, or null when this reader may not download it here and now (S1-E5-31).';
revoke execute on function public.classic_download(text) from public;
grant execute on function public.classic_download(text) to anon, authenticated;

/* ---------- 7. For the loader ---------- */

/*
 * set_classic_download_check(): the loader writes the result of the word-for-word check of one book.
 *
 * Inputs: the book; the fingerprint of the text that was checked; yes or no; the reason of a no; and
 * what a person confirmed for this book (see the column confirmed_rights).
 * A yes never opens a book by itself: Laura's rules are asked at every download.
 * Errors: no_data_found for a book that isn't a public classic; check_violation with the hint
 * text_changed when the text isn't the one that was checked, and for a reason that isn't known.
 * Flow: scripts/classics/mark-checked.py, one book a transaction, after a load and never inside one.
 */
create function public.set_classic_download_check(
  target_story_id uuid, checked_fingerprint text, allowed boolean, reason text default null,
  confirmed text[] default '{}')
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  live_fingerprint text;
  live_stamp text;
begin
  -- Step 1: only a live, public classic.
  if not exists (
      select 1 from public.stories
      join public.classic_works on classic_works.story_id = stories.id
      where stories.id = target_story_id and stories.deleted_at is null
        and stories.visibility = 'public' and stories.classic_author_id is not null) then
    raise exception 'No such public classic.' using errcode = 'no_data_found';
  end if;
  -- Step 2: the text and its stamp in ONE statement, so both describe the same moment.
  select public.classic_text_fingerprint(target_story_id), public.classic_text_stamp(target_story_id)
    into live_fingerprint, live_stamp;
  if live_fingerprint is null or live_fingerprint is distinct from checked_fingerprint then
    raise exception 'The text changed since it was checked.'
      using errcode = 'check_violation', hint = 'text_changed';
  end if;
  -- Step 3: one row a book; a newer check replaces the older one.
  insert into public.classic_download_checks as checks
    (story_id, text_fingerprint, text_stamp, is_allowed, refusal_reason, confirmed_rights)
  values (target_story_id, live_fingerprint, live_stamp, allowed, reason, confirmed)
  on conflict (story_id) do update
    set text_fingerprint = excluded.text_fingerprint, text_stamp = excluded.text_stamp,
        is_allowed = excluded.is_allowed, refusal_reason = excluded.refusal_reason,
        confirmed_rights = excluded.confirmed_rights, checked_at = now();
end;
$$;
comment on function public.set_classic_download_check(uuid, text, boolean, text, text[]) is
  'Loader only: writes that a classic passed (or failed) the word-for-word check, refusing a text that changed since (S1-E5-31).';
revoke execute on function public.set_classic_download_check(uuid, text, boolean, text, text[])
  from public, anon, authenticated, service_role;

/*
 * count_classic_downloads(): how many live classics each source has, by what Laura's rules say.
 *
 * Returns: the site, the answer ('yes' or the word of classic_download_rights_problem()) and the
 * number of books. Numbers only. Errors: none.
 * Flow: Charlie (CLASSICS) runs it through the loader; Laura says yes to the list before the switch.
 */
create function public.count_classic_downloads()
returns table (source_host text, answer text, books bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select lower(substring(works.source_url from '^https://([^/?#]+)')),
    coalesce(public.classic_download_rights_problem(stories.id), 'yes'), count(*)
  from public.stories
  join public.classic_works as works on works.story_id = stories.id
  where stories.deleted_at is null and stories.visibility = 'public' and stories.first_published_at is not null
  group by 1, 2
  order by 3 desc, 1, 2;
$$;
comment on function public.count_classic_downloads() is
  'Loader only: how many live classics each source has, by what the rights rules say about a download (S1-E5-31).';
revoke execute on function public.count_classic_downloads() from public, anon, authenticated, service_role;
