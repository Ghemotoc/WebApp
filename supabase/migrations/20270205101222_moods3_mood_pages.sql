-- MOODS-3: every mood gets its own page for search engines, "/discover/m/<mood>" ("Sad stories
-- and poems"), made by template from the moods table, like the genre pages of SEO-FIX-6 (Robert,
-- 17 Dec 2026: "implement all other proposals", proposal 3 of the genres and tags doc; a page may
-- be listed from one story).
--
-- What it does:
--   1. story_list_search_head() learns list_kind 'mood'.
--   2. sitemap_entries() gains step 15, each mood page with at least one listed story.
-- Who calls it: server/list-page-head.ts (functions/discover/m/[mood].ts) and the hourly sitemap
--   refresh (refresh_sitemap_rows()).
-- What it calls next: story_is_searchable(), the same rule as every list page.

-- 1. -------------------------------------------------------------------------------------------
/**
 * story_list_search_head: what a category, tag, genre or mood page's first HTML and head may say.
 * Unchanged from 20270205101132 except for MOODS-3: list_kind 'mood' (a mood's slug), its
 *   Romanian name, its listed stories (through mood_slugs) and is_listed from one story, like a
 *   category (Robert, 17 Dec 2026).
 * Inputs: list_kind ('category', 'tag', 'genre' or 'mood'); list_key (the category's slug, the tag as the
 *   address spells it: any look-alike form finds the tag, as normalise_tag() decides; only an
 *   approved tag, CMS-1e; or the genre's slug: only a genre for every age, SEO-FIX-6).
 * Returns: null when no such category, tag or genre exists; otherwise
 *   { kind, key, name, story_count, line, is_listed, stories: [{ title, slug }] } where key is the
 *   category's slug, the tag as first written (the canonical form) or the genre's slug, name is
 *   the tag as written, the genre's Romanian name, or null for a category (its name is
 *   interface text, in the locale files), story_count counts
 *   the stories search engines may list, line is staff's line under the title (Romanian, else
 *   English, else null), is_listed is true for a category with one such story or
 *   a tag or genre with tag_page_story_minimum(), and stories holds the newest 12 of them.
 * Errors: none. Security definer because tags and story_tags have no read policy for visitors of
 *   their own; it returns only what the public pages show (story_is_searchable()).
 * Where it fits: server/list-page-head.ts asks it once per page view, with the anon key.
 */
create or replace function public.story_list_search_head(list_kind text, list_key text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  found_category_id uuid;
  found_category_slug text;
  found_tag_id uuid;
  found_tag_name text;
  found_genre_slug text;
  found_genre_name text;
  found_mood_slug text;
  found_mood_name text;
  listed_ids uuid[];
begin
  -- Step 1: find the list; anything else has no head.
  if list_kind = 'category' then
    select categories.id, categories.slug into found_category_id, found_category_slug
    from public.categories where categories.slug = list_key;
    if found_category_id is null then return null; end if;
    select coalesce(array_agg(stories.id), '{}') into listed_ids
    from public.stories
    where stories.category_id = found_category_id and public.story_is_searchable(stories.id);
  elsif list_kind = 'tag' then
    select tags.id, tags.name into found_tag_id, found_tag_name
    from public.tags
    -- Only an approved tag: a waiting one is seen by its writer alone, a rejected one by nobody
    -- (CMS-1e).
    where tags.normalised_name = public.normalise_tag(list_key) and tags.status = 'approved';
    if found_tag_id is null then return null; end if;
    select coalesce(array_agg(story_tags.story_id), '{}') into listed_ids
    from public.story_tags
    where story_tags.tag_id = found_tag_id and public.story_is_searchable(story_tags.story_id);
  elsif list_kind = 'genre' then
    -- SEO-FIX-6: a genre for every age only. An 18+ genre (Erotica) gets no page of its own for
    -- search engines: visitors and under-18s can't open it, so it would be an empty page.
    select genres.slug, genres.name_ro into found_genre_slug, found_genre_name
    from public.genres
    where genres.slug = list_key and genres.minimum_rating = 'all_ages';
    if found_genre_slug is null then return null; end if;
    -- The GIN index on genre_slugs finds the stories (S1-E3-01).
    select coalesce(array_agg(stories.id), '{}') into listed_ids
    from public.stories
    where stories.genre_slugs @> array[found_genre_slug] and public.story_is_searchable(stories.id);
  elsif list_kind = 'mood' then
    -- MOODS-3: a mood page, "/discover/m/<mood>", one of the twelve moods (MOODS-1).
    select moods.slug, moods.name_ro into found_mood_slug, found_mood_name
    from public.moods where moods.slug = list_key;
    if found_mood_slug is null then return null; end if;
    -- The GIN index on mood_slugs finds the stories (MOODS-1).
    select coalesce(array_agg(stories.id), '{}') into listed_ids
    from public.stories
    where stories.mood_slugs @> array[found_mood_slug] and public.story_is_searchable(stories.id);
  else
    return null;
  end if;
  -- Step 2: the count, whether the page may be listed and the newest stories.
  return jsonb_build_object(
    'kind', list_kind,
    'key', coalesce(found_category_slug, found_tag_name, found_genre_slug, found_mood_slug),
    'name', coalesce(found_tag_name, found_genre_name, found_mood_name),
    'story_count', cardinality(listed_ids),
    -- The line staff wrote under the page's title (BOOKS-A06, BOOKS-A09), in Romanian, the
    -- language the app opens in, or English; null when there is none.
    'line', public.list_page_line(list_kind, list_key, 'ro') ->> 'line',
    -- MOODS-3 (Robert, 17 Dec 2026: a page may be listed from one story): a mood page too.
    'is_listed', case when list_kind in ('category', 'mood') then cardinality(listed_ids) >= 1
                      else cardinality(listed_ids) >= public.tag_page_story_minimum() end,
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

comment on function public.story_list_search_head(text, text) is
  'Search words for a category, tag, genre or mood page: name, listed count, is_listed, newest 12 listed stories (SEO-FIX-5, SEO-FIX-6, MOODS-3).';

revoke all on function public.story_list_search_head(text, text) from public;
grant execute on function public.story_list_search_head(text, text) to anon, authenticated;

-- 2. -------------------------------------------------------------------------------------------
-- The same rules as …_index16_teen_adult_front_pages.sql, plus step 15.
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
  );
$$;
