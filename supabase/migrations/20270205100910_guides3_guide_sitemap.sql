-- Lists the writing guides in the sitemap (story GUIDES-3; spec "Guides", 28 Nov 2026: "every
-- published guide is public, indexable and listed in the sitemap automatically, in every language
-- it is published in").
--
-- Story: GUIDES-3. Who calls it: refresh_sitemap_rows() every hour (SITEMAP-1), so a guide joins
-- the sitemap within the hour of going live and leaves it within the hour of being taken down or
-- hidden from search engines; the database tests.
-- What it does:
--   1. sitemap_guide_entries(): at each open place, each guide published in that place's own
--      language (an untranslated language is left out rather than listed with English text, which
--      search engines count as duplicates), under its live area, unless staff hid it; each area and
--      each author with such a guide; and the Guides home when there is any.
--   2. sitemap_entries() gains step 11, which reads it; everything else is as in
--      …_sitemap1_paged_sitemap.sql.

/* ---------- 1. The guides' addresses ---------- */

/**
 * sitemap_guide_entries: the writing guides' addresses for the sitemap.
 * Inputs: none. Returns: (path, changed_on) for each guide, area, author and Guides home at each
 *   place, the day being the newest live guide version behind it.
 * Errors: none. Where it fits: sitemap_entries() step 11 → refresh_sitemap_rows() → sitemap_file().
 */
create function public.sitemap_guide_entries()
returns table (path text, changed_on date)
language sql
stable
security definer
set search_path = ''
as $$
  with places as (
    select '/' || lower(listed.country_code) || '/' || spoken.language_code as prefix,
      spoken.language_code
    from public.website_places() as listed
    cross join unnest(listed.listed_languages) as spoken (language_code)
  ),
  areas as (
    select distinct live.entry_key from public.cms_live_versions('guide_area') as live
    where live.entry_key <> 'home'
  ),
  listed_guides as (
    -- Each guide written in the place's language, in a live area, not hidden from search engines.
    select places.prefix, live.entry_key, live.content ->> 'area' as area_key,
      live.content ->> 'author' as author_key, live.show_from
    from places
    join public.cms_live_versions('guide') as live on live.language_code = places.language_code
    join areas on areas.entry_key = live.content ->> 'area'
    where (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
  )
  select prefix || '/guides/' || area_key || '/' || entry_key, show_from from listed_guides
  union all
  select prefix || '/guides/' || area_key, max(show_from) from listed_guides group by prefix, area_key
  union all
  select prefix || '/guides/authors/' || author_key, max(show_from)
  from listed_guides
  where exists (select 1 from public.cms_live_versions('guide_author') as authors
                where authors.entry_key = listed_guides.author_key)
  group by prefix, author_key
  union all
  select prefix || '/guides', max(show_from) from listed_guides group by prefix;
$$;
comment on function public.sitemap_guide_entries() is
  'Internal: the writing guides'' addresses for the sitemap, in each language they are written in (GUIDES-3).';
revoke all on function public.sitemap_guide_entries() from public, anon, authenticated;

/* ---------- 2. sitemap_entries() lists them ---------- */

-- The same rules as …_sitemap1_paged_sitemap.sql, plus step 11.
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
    union all
    -- Step 11 (GUIDES-3): the writing guides, with the Guides home, their areas and their authors.
    select listed.path, listed.changed_on from public.sitemap_guide_entries() as listed
  );
$$;
