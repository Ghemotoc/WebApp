/*
 * Migration: a category, tag, genre, mood or saved search page is sent sooner (story S1-E5-19,
 * with the night check's finding about /discover/c/poetry; 23 Dec 2026).
 *
 * Why: before the server sends one of these pages it asks for the page's head: how many stories
 * search engines may list there, and the twelve newest. story_list_search_head() and
 * saved_search_head() asked story_is_searchable() about one story at a time. With about 20,000
 * stories that took 2.2 seconds on the live site, so every visitor of such a page waited that long
 * for its first byte, and past the 3 second limit the page went out without its title.
 *
 * What changes, always with the same answers as before:
 *   1. searchable_stories_among() is new and internal: story_is_searchable()'s rule for a whole set
 *      of stories in one read.
 *   2. story_list_search_head() and saved_search_head() use it.
 * No table, policy or grant for members changes, and the 3 second limit stays.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * server/list-page-head.ts. Guarded by supabase/tests/database/609-list-page-heads.test.sql.
 */

/**
 * searchable_stories_among: which of these stories search engines may list (S1-E5-19).
 *
 * The rule is story_is_searchable()'s, written for a whole set: change both together. Test 609
 * compares them for every story.
 *
 * @param candidate_ids - the stories to check, for example every story of a category
 * @returns the IDs that may be listed, each once per time it was given; an empty list for none
 * Errors: none. Internal: called by story_list_search_head() and saved_search_head().
 */
create function public.searchable_stories_among(candidate_ids uuid[])
returns uuid[]
language sql
stable
security definer
set search_path to ''
as $$
  -- Step 1: published once, public, for everyone (not a class's) and not removed by moderators.
  with listable as materialized (
    select stories.id, stories.user_id, stories.classic_author_id
    from unnest(candidate_ids) as candidate (story_id)
    join public.stories on stories.id = candidate.story_id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      -- Few stories are only in the app, so the switch is read for those alone.
      and (stories.is_app_only is not true
           or not public.story_app_only_applies(stories.is_app_only))
      and not exists (
        select 1 from public.moderated_items
        where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
          and moderated_items.restored_at is null)
  ),
  -- Step 2: the writers who allow it, each asked once (INDEX-16: never under 16; from 16 the
  -- writer's switch decides; Robert, 3 and 16 Dec 2026).
  allowing_writers as materialized (
    select writers.user_id
    from (select distinct listable.user_id from listable
          where listable.classic_author_id is null) as writers
    where public.story_writer_allows_search(null, writers.user_id)
  )
  -- Step 3: every classic, and the stories of those writers.
  select coalesce(array_agg(listable.id), '{}')
  from listable
  where listable.classic_author_id is not null
    or listable.user_id in (select allowing_writers.user_id from allowing_writers);
$$;

comment on function public.searchable_stories_among(uuid[]) is
  'Which of these stories search engines may list: story_is_searchable() for a whole set (S1-E5-19).';

-- Only the two functions below call it; they run as their owner.
revoke all on function public.searchable_stories_among(uuid[]) from public, anon, authenticated;

-- story_list_search_head(): the same head as before (SEO-FIX-5, SEO-FIX-6, MOODS-3), with the
-- stories checked as one set in step 1.
CREATE OR REPLACE FUNCTION public.story_list_search_head(list_kind text, list_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.category_id = found_category_id));
  elsif list_kind = 'tag' then
    select tags.id, tags.name into found_tag_id, found_tag_name
    from public.tags
    -- Only an approved tag: a waiting one is seen by its writer alone, a rejected one by nobody
    -- (CMS-1e).
    where tags.normalised_name = public.normalise_tag(list_key) and tags.status = 'approved';
    if found_tag_id is null then return null; end if;
    listed_ids := public.searchable_stories_among(array(
      select story_tags.story_id from public.story_tags where story_tags.tag_id = found_tag_id));
  elsif list_kind = 'genre' then
    -- SEO-FIX-6: a genre for every age only. An 18+ genre (Erotica) gets no page of its own for
    -- search engines: visitors and under-18s can't open it, so it would be an empty page.
    select genres.slug, genres.name_ro into found_genre_slug, found_genre_name
    from public.genres
    where genres.slug = list_key and genres.minimum_rating = 'all_ages';
    if found_genre_slug is null then return null; end if;
    -- The GIN index on genre_slugs finds the stories (S1-E3-01).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.genre_slugs @> array[found_genre_slug]));
  elsif list_kind = 'mood' then
    -- MOODS-3: a mood page, "/discover/m/<mood>", one of the twelve moods (MOODS-1).
    select moods.slug, moods.name_ro into found_mood_slug, found_mood_name
    from public.moods where moods.slug = list_key;
    if found_mood_slug is null then return null; end if;
    -- The GIN index on mood_slugs finds the stories (MOODS-1).
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.mood_slugs @> array[found_mood_slug]));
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
$function$;

-- saved_search_head(): the same head as before (SAVED-1), with the stories checked as one set in
-- step 2.
CREATE OR REPLACE FUNCTION public.saved_search_head(list_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  filters record;
  listed_ids uuid[];
begin
  -- Step 1: the filters; anything else has no head.
  select * into filters from public.saved_search_parts(list_key);
  if not found then return null; end if;
  -- Step 2: the stories search engines may list with every filter.
  listed_ids := public.searchable_stories_among(array(
    select stories.id
    from public.stories
    left join public.categories on categories.id = stories.category_id
    where (filters.category_slug is null or categories.slug = filters.category_slug)
      and (filters.genre_slug is null or stories.genre_slugs @> array[filters.genre_slug])
      and (filters.mood_slug is null or stories.mood_slugs @> array[filters.mood_slug])));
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
$function$;
