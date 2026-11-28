/*
 * Migration: a sitemap that keeps working as the site grows (bug fix SITEMAP-1, 28 Nov 2026).
 *
 * Why: after the classics load (about 1,000 books and their chapters) /sitemap.xml answered 503
 * and Google reported "Couldn't fetch". sitemap_entries() walks every public story and every
 * classic chapter, checking each chapter's readability one by one; at that size the visitor's
 * database role (anon, 3 seconds per statement) stops it before it finishes. Even when it
 * finished, the database hands a visitor at most 1,000 rows per answer, so most books were left
 * out. Robert, 28 Nov 2026, 19:44 UTC: "it should be getting better because it will be even
 * larger if it becomes popular".
 *
 * What it does:
 *   1. sitemap_rows keeps a ready-made copy of sitemap_entries(), numbered 1, 2, 3 ... It is
 *      rebuilt every hour by pg_cron (refresh_sitemap_rows()), where no visitor's time limit
 *      applies, and once at the end of this migration.
 *   2. The site serves a sitemap index (the sitemaps.org format for large sites) that points to
 *      files of sitemap_page_size() addresses each. Google reads up to 50,000 per file; ours hold
 *      10,000, so each answer stays small and quick however many books there are.
 *   3. sitemap_files(), sitemap_file(page) and sitemap_classic_slugs() read the copy and answer
 *      with one jsonb value each, so the 1,000-row limit never cuts them short.
 *
 * Who calls it: server/sitemap.ts, from functions/sitemap.xml.ts, functions/sitemaps/[page].ts and
 * functions/robots.txt.ts (and the local plugin in server/pages-functions-plugin.ts).
 * What it calls: sitemap_entries() (unchanged rules: which addresses search engines may list).
 */

/* ---------- 1. The ready-made copy ---------- */

create table public.sitemap_rows (
  -- The address's place in the sitemap, from 1. File n holds places (n - 1) * size + 1 to n * size.
  position integer primary key check (position > 0),
  -- The address without the site's origin, for example "/s/ion-creanga-amintiri/1".
  path text not null,
  -- When the page last changed, or null when unknown.
  changed_on date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.sitemap_rows is
  'kind: platform. A copy of sitemap_entries(), rebuilt every hour, read through sitemap_file() (SITEMAP-1). Holds only public addresses.';

alter table public.sitemap_rows enable row level security;

-- Staff who may see the settings may read the copy, to check what search engines are given.
-- Visitors never read the table itself: they get it through the security definer functions below.
create policy sitemap_rows_select_staff on public.sitemap_rows
  for select to authenticated
  using ((select public.staff_may('settings', 'view')));

grant select on public.sitemap_rows to authenticated;

/* ---------- 2. Rebuilding the copy ---------- */

/*
 * refresh_sitemap_rows(): rebuilds sitemap_rows from sitemap_entries().
 * Inputs: none. Returns: how many addresses the sitemap now holds.
 * Errors: none of its own; if sitemap_entries() fails, the old copy stays (one transaction).
 * Flow: pg_cron every hour, and sitemap_files() the first time when the copy is still empty.
 * Readers keep seeing the old copy until the new one is committed (delete, not truncate, so no
 * lock stops them).
 */
create or replace function public.refresh_sitemap_rows()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  address_count integer;
begin
  -- Step 1: drop the old copy (inside this transaction; readers still see it until commit).
  delete from public.sitemap_rows where true;
  -- Step 2: number the addresses by path, so a book's chapters sit side by side in one file.
  insert into public.sitemap_rows (position, path, changed_on)
  select row_number() over (order by entries.path), entries.path, entries.changed_on
  from public.sitemap_entries() as entries;
  get diagnostics address_count = row_count;
  return address_count;
end;
$$;

comment on function public.refresh_sitemap_rows() is
  'Internal: rebuilds the sitemap copy from sitemap_entries() (SITEMAP-1); pg_cron every hour.';
revoke execute on function public.refresh_sitemap_rows() from public, anon, authenticated;

/* ---------- 3. What visitors and search engines read ---------- */

/*
 * sitemap_page_size(): how many addresses one sitemap file holds (10,000; Google's limit is
 * 50,000 per file). Inputs: none. Returns: the number.
 */
create or replace function public.sitemap_page_size()
returns integer
language sql
immutable
set search_path = ''
as $$
  select 10000;
$$;

comment on function public.sitemap_page_size() is
  'How many addresses one sitemap file holds (SITEMAP-1).';
grant execute on function public.sitemap_page_size() to anon, authenticated;

/*
 * sitemap_files(): the list for the sitemap index.
 * Inputs: none.
 * Returns: a jsonb array, one object per file: {"page": 1, "changed_on": "2026-11-28"}, where
 *   changed_on is the newest change of any address in that file (null when none is known).
 * Errors: none. When the copy has never been built (a new database), it builds it first.
 * Flow: GET /sitemap.xml (server/sitemap.ts).
 */
create or replace function public.sitemap_files()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  files jsonb;
begin
  -- Step 1: a new database has no copy yet; build it once so the sitemap is never empty.
  if not exists (select 1 from public.sitemap_rows) then
    perform public.refresh_sitemap_rows();
  end if;
  -- Step 2: one entry per file of sitemap_page_size() addresses.
  select coalesce(jsonb_agg(jsonb_build_object('page', pages.page, 'changed_on', pages.changed_on)
                            order by pages.page), '[]'::jsonb)
  into files
  from (
    select (rows.position - 1) / public.sitemap_page_size() + 1 as page,
      max(rows.changed_on) as changed_on
    from public.sitemap_rows as rows
    group by 1
  ) as pages;
  return files;
end;
$$;

comment on function public.sitemap_files() is
  'The sitemap index: one {page, changed_on} per sitemap file (SITEMAP-1).';
revoke all on function public.sitemap_files() from public;
grant execute on function public.sitemap_files() to anon, authenticated;

/*
 * sitemap_file(page_number): the addresses in one sitemap file.
 * Inputs: page_number, from 1.
 * Returns: a jsonb array of {"path": "/s/...", "changed_on": "2026-11-28" or null}, in order;
 *   an empty array for a page past the end (the site then answers 404).
 * Errors: none.
 * Flow: GET /sitemaps/<page>.xml (server/sitemap.ts).
 */
create or replace function public.sitemap_file(page_number integer)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('path', rows.path, 'changed_on', rows.changed_on)
                            order by rows.position), '[]'::jsonb)
  from public.sitemap_rows as rows
  -- The primary key finds the range directly, so each file costs the same however big the site.
  where rows.position > (page_number - 1) * public.sitemap_page_size()
    and rows.position <= page_number * public.sitemap_page_size();
$$;

comment on function public.sitemap_file(integer) is
  'The addresses in one sitemap file, as a jsonb array of {path, changed_on} (SITEMAP-1).';
revoke all on function public.sitemap_file(integer) from public;
grant execute on function public.sitemap_file(integer) to anon, authenticated;

/*
 * sitemap_classic_slugs(): the classics whose chapters the sitemap lists, for robots.txt (AI
 * crawlers may read those chapters, GROWTH-2). Since GROWTH-4 only a classic's chapters are
 * listed, so every "/s/<story>/<chapter>" address names a classic.
 * Inputs: none. Returns: a jsonb array of story slugs, each once, in order.
 * Flow: GET /robots.txt (server/sitemap.ts).
 */
create or replace function public.sitemap_classic_slugs()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(slugs.slug order by slugs.slug), '[]'::jsonb)
  from (
    select distinct substring(rows.path from '^/s/([^/]+)/[^/]+$') as slug
    from public.sitemap_rows as rows
    where rows.path ~ '^/s/[^/]+/[^/]+$'
  ) as slugs;
$$;

comment on function public.sitemap_classic_slugs() is
  'The classics whose chapters the sitemap lists, for robots.txt (SITEMAP-1).';
revoke all on function public.sitemap_classic_slugs() from public;
grant execute on function public.sitemap_classic_slugs() to anon, authenticated;

/* ---------- 4a. sitemap_entries() lists every address ---------- */

-- The same rules as COUNTRY-2 (20270205100823), without the old "limit 50000": the copy is split
-- into files of sitemap_page_size(), so a site of any size is listed in full.
-- Inputs: none. Returns: every address search engines may list, with the day it last changed.
-- Flow: refresh_sitemap_rows() every hour; the database tests.
create or replace function public.sitemap_entries()
returns table (path text, changed_on date)
language sql
stable
security definer
set search_path = ''
as $$
  with places as (
    -- Each open market in each of its open languages: "/ro/ro", "/ro/en".
    select listed.country_code, spoken.language_code,
      '/' || lower(listed.country_code) || '/' || spoken.language_code as prefix
    from public.website_places() as listed
    cross join unnest(listed.listed_languages) as spoken (language_code)
  )
  (
    -- Step 1: the home page and the help centre at each place, and Discover. The home page and
    -- Discover change every day.
    select places.prefix, public.romania_today() from places
    union all
    select '/discover', public.romania_today()
    union all
    select places.prefix || '/help', null::date from places
    union all
    -- Step 2: each help page a visitor there can read (in that language or in English), unless
    -- staff hid it (S1-E11-37).
    select places.prefix || '/help/' || live.entry_key, max(live.show_from)
    from places
    join public.cms_live_versions('help_page') as live
      on (live.market_code is null or live.market_code = places.country_code)
      and live.language_code in (places.language_code, 'en')
    where (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    group by places.prefix, live.entry_key
    union all
    -- Step 3: each landing page with a live version, unless staff hid it (S1-E11-38).
    select places.prefix || '/c/' || pages.slug, live.show_from
    from places
    cross join public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.archived_at is null and live.id is not null
      and (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    union all
    -- Step 4: public stories: published once, public, for everyone (not a class's), readable on
    -- the web, not deleted and not hidden by a moderator. Every rating alike (S1-E11-36).
    select '/s/' || stories.slug, coalesce(stories.last_chapter_published_at, stories.first_published_at)::date
    from public.stories
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- COUNTRY-2: a story hidden in some countries keeps its book page here; readers there see
      -- "Sorry, this book isn't available in your country" (Robert, 27 Nov 2026, 22:17 UTC).
    union all
    -- Step 5 (GROWTH-2, narrowed by GROWTH-4): each readable chapter of a public-domain classic
    -- listed in step 4. A writer's chapters stay out of search (Robert, 26 Nov 2026, 19:45 UTC:
    -- "the chapters of user generated content should not be crawlable, just the book page").
    -- 16+ and 18+ chapters show visitors no text, so they stay out too.
    select '/s/' || stories.slug || '/' || chapters.code,
      coalesce(chapters.edited_at, chapters.first_published_at)::date
    from public.stories
    join public.chapters on chapters.story_id = stories.id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and stories.rating not in ('16_plus', '18_plus')
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- COUNTRY-2: no chapter of a story hidden anywhere is listed, a classic's included.
      and cardinality(stories.hidden_in_countries) = 0
      and stories.classic_author_id is not null
      and public.chapter_is_readable(chapters.id)
    union all
    -- Step 6 (GROWTH-3): the profile of each adult who shows it to everyone and has a story in
    -- step 4 or a public reading list in step 7. Under-18s never appear here (Robert, 26 Nov
    -- 2026, 15:13 UTC: "Profile for adults").
    select '/u/' || profiles.handle, profiles.updated_at::date
    from public.profiles
    where public.profile_is_searchable(profiles.id)
      and (exists (select 1 from public.stories
                   where stories.user_id = profiles.id and public.story_is_searchable(stories.id))
           or exists (select 1 from public.reading_lists
                      where reading_lists.user_id = profiles.id
                        and public.reading_list_is_searchable(reading_lists.id)))
    union all
    -- Step 7 (GROWTH-3): each public reading list of such an adult with a listed story in it.
    select '/library/lists/' || reading_lists.id, reading_lists.updated_at::date
    from public.reading_lists
    where public.reading_list_is_searchable(reading_lists.id)
    union all
    -- Step 8 (GROWTH-3): each category's See all page, once a listed story is in it.
    select '/discover/c/' || categories.slug, public.romania_today()
    from public.categories
    where exists (select 1 from public.stories
                  where stories.category_id = categories.id and public.story_is_searchable(stories.id))
    union all
    -- Step 9 (GROWTH-4): each live thread in a staff forum or in a fully public space (Robert,
    -- 26 Nov 2026, 19:47 and 19:48 UTC: "public forum threads"; "fully public spaces can be
    -- crawlable and indexable"). Private spaces and classes never appear.
    select '/forums/' || forums.slug || '/' || forum_threads.thread_number,
      forum_threads.last_post_at::date
    from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id and forums.deleted_at is null
    where forum_threads.deleted_at is null
      and not public.is_moderated_away('forum_thread', forum_threads.id)
      and (forums.space_id is null or public.space_is_searchable(forums.space_id))
    union all
    -- Step 10 (GROWTH-4): each fully public space's own page.
    select '/spaces/' || spaces.slug, spaces.updated_at::date
    from public.spaces
    where public.space_is_searchable(spaces.id)
  );
$$;

/* ---------- 4. sitemap_entries() keeps its grant ---------- */

-- The site no longer calls it (it reads the copy), but it stays readable by visitors as before:
-- the database tests check "what a visitor's sitemap lists" through it, and it holds only public
-- addresses. The anon role's 3-second limit keeps a repeated call from running long.

/* ---------- 5. Every hour, and once now ---------- */

select cron.schedule('refresh-sitemap-rows', '23 * * * *', 'select public.refresh_sitemap_rows()');

-- The first copy now, so search engines don't wait for the hour. If the database stops it for
-- taking too long, the migration still goes through and the hourly job builds it instead.
do $$
begin
  perform public.refresh_sitemap_rows();
exception when query_canceled then
  raise notice 'The sitemap copy will be built by the hourly job.';
end;
$$;
