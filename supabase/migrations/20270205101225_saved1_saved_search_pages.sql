-- SAVED-1: saved-search pages, the filtered Discover lists with a fixed address of their own
-- (Robert, 17 Dec 2026, proposal 4 of the genres and tags doc: "Discover's filters give every
-- filtered result a clean, fixed address, such as /discover/poetry/sad … A page exists only for
-- filters that really exist and from 1 matching story. Filters always sit in one fixed order …
-- at most three filters combine … the sitemap lists them").
--
-- Addresses (src/lib/savedSearch.ts builds the same ones): the form (category), the genre and
-- the mood, in that order, two or three of them: "/discover/poetry/sad",
-- "/discover/fiction/romance", "/discover/romance/sad", "/discover/fiction/romance/sad".
--
-- What it does:
--   1. tag_page_story_minimum() becomes 1 (Robert, 17 Dec 2026: "1 story is enough for a page.
--      All open to Google; Google decides"), so tag and genre pages are listed from one story too.
--   2. saved_search_parts(text): reads an address's parts into a form, a genre and a mood.
--   3. saved_search_head(text): what a saved-search page's first HTML and head may say.
--   4. saved_search_paths(): every combination with at least one listed story.
--   5. sitemap_entries() gains step 16, those addresses.
-- Who calls it: server/list-page-head.ts (functions/discover/[first]/[second].ts and
--   [first]/[second]/[third].ts) and the hourly sitemap refresh (refresh_sitemap_rows()).
-- What it calls next: story_is_searchable(), the same rule as every list page.

-- 1. -------------------------------------------------------------------------------------------
/**
 * tag_page_story_minimum: the fewest searchable stories a tag or genre page needs to be listed.
 * Input: none. Returns: 1 (SAVED-1; Robert, 17 Dec 2026: every page from one story is open to
 *   search engines; it was 5 from SEO-FIX-5).
 * Errors: none. Where it fits: story_list_search_head() and sitemap steps 12 and 14.
 */
create or replace function public.tag_page_story_minimum()
returns integer
language sql
immutable
set search_path = ''
as $$
  select 1;
$$;

comment on function public.tag_page_story_minimum() is
  'Fewest searchable stories before a tag or genre page is listed for search engines: 1 (SEO-FIX-5, SAVED-1).';

-- 2. -------------------------------------------------------------------------------------------
/**
 * saved_search_parts: reads a saved search's address into its form, genre and mood.
 * Input: list_key, the address after "/discover/" ("poetry/sad", "fiction/romance/sad").
 * Returns: one row (category_slug, genre_slug, mood_slug), each null when the address leaves it
 *   out, or no row when the address can't be a saved search: fewer than two or more than three
 *   parts, a form, genre (open to every age) or mood that doesn't exist, or the parts in another
 *   order. A form comes first when there is one; a genre and a mood never share a slug, so the
 *   moods table tells them apart. The same rule as parseSavedSearchSegments() in
 *   src/lib/savedSearch.ts.
 * Errors: none. Where it fits: saved_search_head().
 */
create or replace function public.saved_search_parts(list_key text)
returns table (category_slug text, genre_slug text, mood_slug text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  parts text[] := string_to_array(trim(both '/' from coalesce(list_key, '')), '/');
  first_part text := parts[1];
  found_category text;
  rest text[];
begin
  -- Step 1: two or three parts.
  if cardinality(parts) not between 2 and 3 then return; end if;
  -- Step 2: a form in front, if the first part names one.
  select categories.slug into found_category from public.categories
  where categories.slug = first_part;
  rest := case when found_category is null then parts else parts[2:] end;
  if found_category is null and cardinality(parts) = 3 then return; end if;
  -- Step 3: the rest is a genre then a mood, a genre alone or a mood alone (after a form).
  if cardinality(rest) = 2 then
    if exists (select 1 from public.genres
               where genres.slug = rest[1] and genres.minimum_rating = 'all_ages')
       and exists (select 1 from public.moods where moods.slug = rest[2]) then
      return query select found_category, rest[1], rest[2];
    end if;
  elsif exists (select 1 from public.moods where moods.slug = rest[1]) then
    return query select found_category, null::text, rest[1];
  elsif exists (select 1 from public.genres
                where genres.slug = rest[1] and genres.minimum_rating = 'all_ages') then
    return query select found_category, rest[1], null::text;
  end if;
end;
$$;

comment on function public.saved_search_parts(text) is
  'A saved-search address ("poetry/sad") read into its form, genre and mood, or no row (SAVED-1).';

revoke all on function public.saved_search_parts(text) from public;
grant execute on function public.saved_search_parts(text) to anon, authenticated;

-- 3. -------------------------------------------------------------------------------------------
/**
 * saved_search_head: what a saved-search page's first HTML and head may say.
 * Input: list_key, the address after "/discover/" ("poetry/sad").
 * Returns: null when the address is no saved search (saved_search_parts()); otherwise
 *   { kind: 'saved', key, category_slug, genre_slug, genre_group, genre_name_en, genre_name_ro,
 *     mood_slug, mood_name_en, mood_name_ro, story_count, is_listed, stories: [{ title, slug }] }
 *   where key is the address in its one order, story_count counts the stories search engines may
 *   list with every filter, is_listed is true from one such story (Robert, 17 Dec 2026), and
 *   stories holds the newest 12.
 * Errors: none. Security definer like story_list_search_head(): it returns only what the public
 *   pages show (story_is_searchable()).
 * Where it fits: server/list-page-head.ts asks it once per page view, with the anon key.
 */
create or replace function public.saved_search_head(list_key text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  filters record;
  listed_ids uuid[];
begin
  -- Step 1: the filters; anything else has no head.
  select * into filters from public.saved_search_parts(list_key);
  if not found then return null; end if;
  -- Step 2: the stories search engines may list with every filter.
  select coalesce(array_agg(stories.id), '{}') into listed_ids
  from public.stories
  left join public.categories on categories.id = stories.category_id
  where (filters.category_slug is null or categories.slug = filters.category_slug)
    and (filters.genre_slug is null or stories.genre_slugs @> array[filters.genre_slug])
    and (filters.mood_slug is null or stories.mood_slugs @> array[filters.mood_slug])
    and public.story_is_searchable(stories.id);
  -- Step 3: the names, the count and the newest stories.
  return jsonb_build_object(
    'kind', 'saved',
    'key', concat_ws('/', filters.category_slug, filters.genre_slug, filters.mood_slug),
    'category_slug', filters.category_slug,
    'genre_slug', filters.genre_slug,
    'genre_group', (select genres.group_key from public.genres where genres.slug = filters.genre_slug),
    'genre_name_en', (select genres.name_en from public.genres where genres.slug = filters.genre_slug),
    'genre_name_ro', (select genres.name_ro from public.genres where genres.slug = filters.genre_slug),
    'mood_slug', filters.mood_slug,
    'mood_name_en', (select moods.name_en from public.moods where moods.slug = filters.mood_slug),
    'mood_name_ro', (select moods.name_ro from public.moods where moods.slug = filters.mood_slug),
    'story_count', cardinality(listed_ids),
    'is_listed', cardinality(listed_ids) >= 1,
    'stories', coalesce((
      select jsonb_agg(jsonb_build_object('title', newest.title, 'slug', newest.slug)
                       order by newest.first_published_at desc)
      from (
        select stories.title, stories.slug, stories.first_published_at
        from public.stories
        where stories.id = any (listed_ids)
        order by stories.first_published_at desc nulls last
        limit 12
      ) as newest
    ), '[]'::jsonb)
  );
end;
$$;

comment on function public.saved_search_head(text) is
  'Search words for a saved-search page ("/discover/poetry/sad"): its filters and names, listed count, is_listed from 1, newest 12 listed stories (SAVED-1).';

revoke all on function public.saved_search_head(text) from public;
grant execute on function public.saved_search_head(text) to anon, authenticated;

-- 4. -------------------------------------------------------------------------------------------
/**
 * saved_search_paths: every saved-search address with at least one listed story: for each
 *   listed story, its form with each of its genres, its form with each of its moods, each genre
 *   with each mood, and all three together. Genres open to every age only.
 * Input: none. Returns: path ("/discover/poetry/sad"), in the one order of savedSearchPath().
 *   A genre whose slug is also a form's ("plays") has no address without a form in front, so
 *   that genre-and-mood pair is left out (it would read as the form).
 * Errors: none. Where it fits: sitemap_entries() step 16.
 */
create or replace function public.saved_search_paths()
returns table (path text)
language sql
stable
security definer
set search_path = ''
as $$
  with listed as (
    -- Each listed story's form, genres for every age and moods.
    select categories.slug as category_slug, stories.genre_slugs, stories.mood_slugs
    from public.stories
    join public.categories on categories.id = stories.category_id
    where public.story_is_searchable(stories.id)
  ),
  story_genres as (
    select listed.category_slug, story_genre.slug as genre_slug, listed.mood_slugs
    from listed
    cross join unnest(listed.genre_slugs) as story_genre (slug)
    join public.genres on genres.slug = story_genre.slug and genres.minimum_rating = 'all_ages'
  )
  select distinct combined.path from (
    -- A form and a genre.
    select '/discover/' || story_genres.category_slug || '/' || story_genres.genre_slug
    from story_genres
    union all
    -- A form and a mood.
    select '/discover/' || listed.category_slug || '/' || story_mood.slug
    from listed cross join unnest(listed.mood_slugs) as story_mood (slug)
    union all
    -- A genre and a mood, unless the genre's slug reads as a form.
    select '/discover/' || story_genres.genre_slug || '/' || story_mood.slug
    from story_genres cross join unnest(story_genres.mood_slugs) as story_mood (slug)
    where not exists (select 1 from public.categories
                      where categories.slug = story_genres.genre_slug)
    union all
    -- All three.
    select '/discover/' || story_genres.category_slug || '/' || story_genres.genre_slug || '/'
      || story_mood.slug
    from story_genres cross join unnest(story_genres.mood_slugs) as story_mood (slug)
  ) as combined (path);
$$;

comment on function public.saved_search_paths() is
  'Every saved-search address with at least one listed story, for the sitemap (SAVED-1).';

revoke all on function public.saved_search_paths() from public, anon, authenticated;

-- 5. -------------------------------------------------------------------------------------------
-- The same rules as …_moods3_mood_pages.sql, plus step 16.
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
      -- INDEX-16: every rating, Young Adult and Adult included (Robert, 16 Dec 2026, 18:10 UTC),
      -- and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
      and public.story_writer_allows_search(stories.classic_author_id, stories.user_id)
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
    union all
    -- Step 11 (GUIDES-3): the writing guides, with the Guides home, their areas and their authors.
    select listed.path, listed.changed_on from public.sitemap_guide_entries() as listed
    union all
    -- Step 12 (SEO-FIX-5): each tag page with at least tag_page_story_minimum() listed stories,
    -- under the tag as first written, so a new tag joins by itself once enough stories use it.
    select '/discover/t/' || public.url_path_segment(tags.name), public.romania_today()
    from public.tags
    where tags.status = 'approved'
      and (select count(*) from public.story_tags
           where story_tags.tag_id = tags.id and public.story_is_searchable(story_tags.story_id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 13 (SEO-FIX-5): each legal document with a live version (terms, privacy notice,
    -- community guidelines and the rest), at /legal/<document>, dated by its newest version.
    select '/legal/' || documents.slug, max(versions.published_at)::date
    from public.legal_documents as documents
    join public.legal_document_versions as versions
      on versions.document_id = documents.id and versions.published_at <= now()
    group by documents.slug
    union all
    -- Step 14 (SEO-FIX-6): each genre page for every age with at least tag_page_story_minimum()
    -- listed stories, so a genre staff add later joins by itself once enough stories use it.
    select '/discover/g/' || genres.slug, public.romania_today()
    from public.genres
    where genres.minimum_rating = 'all_ages'
      and (select count(*) from public.stories
           where stories.genre_slugs @> array[genres.slug] and public.story_is_searchable(stories.id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 15 (MOODS-3): each mood page with at least one listed story (Robert, 17 Dec 2026:
    -- "Google lists them when Google wants").
    select '/discover/m/' || moods.slug, public.romania_today()
    from public.moods
    where exists (select 1 from public.stories
                  where stories.mood_slugs @> array[moods.slug]
                    and public.story_is_searchable(stories.id))
    union all
    -- Step 16 (SAVED-1): each saved-search page with at least one listed story.
    select saved.path, public.romania_today()
    from public.saved_search_paths() as saved
  );
$$;
