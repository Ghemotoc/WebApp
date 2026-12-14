-- SEO-FIX-5: category and tag pages get their search words from the database by themselves, and
-- tags with enough stories join the sitemap (Robert, 14 Dec 2026, thread "SEO · Fix short titles
-- and thin homepage": "the categories if they can be auto-created when new categories/tags pop
-- up, that would be better").
--
-- Story: SEO-FIX-5. Who calls it: server/list-page-head.ts on Cloudflare (functions/discover/c
-- and functions/discover/t) for story_list_search_head(); refresh_sitemap_rows() every hour
-- (SITEMAP-1) for sitemap_entries(); the database tests.
-- What it does:
--   1. url_path_segment(): one part of an address, percent-encoded exactly as the browser's
--      encodeURIComponent() does it, so the sitemap and the page's canonical link agree on a tag
--      such as "set in Romania" ("/discover/t/set%20in%20Romania").
--   2. tag_page_story_minimum(): 5, the fewest stories a tag page needs before search engines are
--      told about it. A tag with one or two stories is the "thin content" Bing warned about on
--      14 Dec 2026; below the minimum the page still opens for people but says noindex. One
--      place to change it.
--   3. story_list_search_head(list_kind, list_key): what a category or tag page's first HTML may
--      say: the tag as written, how many stories search engines may list on it, whether the page
--      itself may be listed and the newest of those stories (title and address). Only stories
--      story_is_searchable() lets search engines list are counted or named, so nothing here is
--      more than the public pages already show.
--   4. sitemap_entries() gains step 12, each tag page with at least the minimum, and step 13,
--      each legal document with a live version (server/legal-head.ts gives them their words).
--      Everything else is as in …_guides3_guide_sitemap.sql.

-- 1. -------------------------------------------------------------------------------------------

/**
 * url_path_segment: one part of an address, percent-encoded like encodeURIComponent().
 * Input: the text (a tag as written). Returns: the text with every character but
 *   A-Z a-z 0-9 - _ . ! ~ * ' ( ) written as %XX for each of its UTF-8 bytes (upper-case hex).
 * Errors: none. Where it fits: sitemap step 12, so a tag's address there is the same text the
 *   app's links and the page's canonical link use (src/features/discovery/lib/listAddresses.ts).
 */
create or replace function public.url_path_segment(segment text)
returns text
language sql
immutable
set search_path = ''
as $$
  select coalesce(string_agg(
    case
      -- Characters encodeURIComponent() leaves as they are stay one character.
      when characters.letter ~ '^[A-Za-z0-9_.!~*''()-]$' then characters.letter
      -- Every other character becomes %XX for each byte of its UTF-8 form.
      else upper(regexp_replace(encode(convert_to(characters.letter, 'UTF8'), 'hex'),
                                '(..)', '%\1', 'g'))
    end, '' order by characters.position), '')
  from regexp_split_to_table(coalesce(segment, ''), '') with ordinality
    as characters (letter, position)
  where characters.letter <> '';
$$;

comment on function public.url_path_segment(text) is
  'One address part percent-encoded like encodeURIComponent(), for sitemap tag addresses (SEO-FIX-5).';


-- 2. -------------------------------------------------------------------------------------------

/**
 * tag_page_story_minimum: the fewest searchable stories a tag page needs to be listed.
 * Input: none. Returns: 5.
 * Errors: none. Where it fits: story_list_search_head() and sitemap step 12. Below it a tag page
 *   is thin content (Bing Webmaster feedback, 14 Dec 2026), so it says noindex.
 */
create or replace function public.tag_page_story_minimum()
returns integer
language sql
immutable
set search_path = ''
as $$
  select 5;
$$;

comment on function public.tag_page_story_minimum() is
  'Fewest searchable stories before a tag page is listed for search engines (SEO-FIX-5).';


-- 3. -------------------------------------------------------------------------------------------

/**
 * story_list_search_head: what a category or tag page's first HTML and head may say.
 * Inputs: list_kind ('category' or 'tag'); list_key (the category's slug, or the tag as the
 *   address spells it: any look-alike form finds the tag, as normalise_tag() decides; only an
 *   approved tag, CMS-1e).
 * Returns: null when no such category or tag exists; otherwise
 *   { kind, key, name, story_count, line, is_listed, stories: [{ title, slug }] } where key is the
 *   category's slug or the tag as first written (the canonical form), name is the tag as written
 *   or null for a category (its name is interface text, in the locale files), story_count counts
 *   the stories search engines may list, line is staff's line under the title (Romanian, else
 *   English, else null), is_listed is true for a category with one such story or
 *   a tag with tag_page_story_minimum(), and stories holds the newest 12 of them.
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
  else
    return null;
  end if;
  -- Step 2: the count, whether the page may be listed and the newest stories.
  return jsonb_build_object(
    'kind', list_kind,
    'key', coalesce(found_category_slug, found_tag_name),
    'name', found_tag_name,
    'story_count', cardinality(listed_ids),
    -- The line staff wrote under the page's title (BOOKS-A06, BOOKS-A09), in Romanian, the
    -- language the app opens in, or English; null when there is none.
    'line', public.list_page_line(list_kind, list_key, 'ro') ->> 'line',
    'is_listed', case when list_kind = 'category' then cardinality(listed_ids) >= 1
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
  'Search words for a category or tag page: name, listed count, is_listed, newest 12 listed stories (SEO-FIX-5).';

revoke all on function public.story_list_search_head(text, text) from public;
grant execute on function public.story_list_search_head(text, text) to anon, authenticated;

-- 4. -------------------------------------------------------------------------------------------

-- The same rules as …_guides3_guide_sitemap.sql, plus steps 12 and 13.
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
  );
$$;
