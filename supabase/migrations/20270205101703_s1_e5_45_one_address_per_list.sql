-- S1-E5-45: one address for each list of plays.
--
-- Why: "Plays" is a form and a genre, so /discover/plays/plays/sad and /discover/plays/sad show the
-- same works under two addresses. Search engines then choose one by themselves. Asked for by Leo
-- (SEO), ordered by Oscar (BUILD ORDER), 31 December 2026.
-- What changes: while both lists hold the same works, the longer page names the shorter one as its
-- main address and the sitemap has only the shorter one. If one play misses the genre, the lists
-- differ and both stay as they are. The longer page stays open for old links.
-- Changes functions only: no table, no stored row. The sitemap's copy follows with its next build.
-- Test: supabase/tests/database/728-one-address-per-list.test.sql.

-- 1. The rule, in one place.
create or replace function public.saved_search_repeats_shorter(
  category_slug text, genre_slug text, mood_slug text) returns boolean
  language sql stable security definer
  set search_path to ''
as $$
  select genre_slug is not null and mood_slug is not null and genre_slug = category_slug
    -- The longer list is always a part of the shorter one, so they are the same as long as no
    -- listed story of this form and mood misses the genre.
    and not exists (
      select 1 from public.stories
      join public.categories on categories.id = stories.category_id
      where categories.slug = saved_search_repeats_shorter.category_slug
        and stories.mood_slugs @> array[saved_search_repeats_shorter.mood_slug]
        and not stories.genre_slugs @> array[saved_search_repeats_shorter.genre_slug]
        and public.story_is_searchable(stories.id));
$$;

comment on function public.saved_search_repeats_shorter(text, text, text) is
  'Internal: true when a list with a form, a genre and a mood holds the same works as the list without the genre, as plays/plays/sad and plays/sad do. saved_search_head() and saved_search_paths() use it, so search engines keep one address (S1-E5-45).';
revoke all on function public.saved_search_repeats_shorter(text, text, text)
  from public, anon, authenticated;

-- 2. The head names the shorter address.
CREATE OR REPLACE FUNCTION public.saved_search_head(list_key text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  filters record;
  listed_ids uuid[];
  main_genre text;
begin
  -- Step 1: the filters; anything else has no head.
  select * into filters from public.saved_search_parts(list_key);
  if not found then return null; end if;
  -- Step 2: the stories search engines may list with every filter, checked in one go (S1-E5-19).
  listed_ids := public.searchable_stories_among(array(
    select stories.id
    from public.stories
    left join public.categories on categories.id = stories.category_id
    where (filters.category_slug is null or categories.slug = filters.category_slug)
      and (filters.genre_slug is null or stories.genre_slugs @> array[filters.genre_slug])
      and (filters.mood_slug is null or stories.mood_slugs @> array[filters.mood_slug])));
  -- Step 3 (S1-E5-45): the address search engines should keep. plays/plays/sad names plays/sad
  -- while both hold the same works; the page itself stays open under both.
  main_genre := case when public.saved_search_repeats_shorter(
    filters.category_slug, filters.genre_slug, filters.mood_slug) then null else filters.genre_slug end;
  -- Step 4: the names, the count and the newest stories.
  return jsonb_build_object(
    'kind', 'saved',
    'key', concat_ws('/', filters.category_slug, main_genre, filters.mood_slug),
    'category_slug', filters.category_slug,
    'genre_slug', filters.genre_slug,
    'genre_group', (select genres.group_key from public.genres where genres.slug = filters.genre_slug),
    'genre_name_en', (select genres.name_en from public.genres where genres.slug = filters.genre_slug),
    'genre_name_ro', (select genres.name_ro from public.genres where genres.slug = filters.genre_slug),
    'genre_names', (select genres.names from public.genres where genres.slug = filters.genre_slug),
    'mood_slug', filters.mood_slug,
    'mood_name_en', (select moods.name_en from public.moods where moods.slug = filters.mood_slug),
    'mood_name_ro', (select moods.name_ro from public.moods where moods.slug = filters.mood_slug),
    'mood_names', (select moods.names from public.moods where moods.slug = filters.mood_slug),
    'story_count', cardinality(listed_ids),
    'is_listed', cardinality(listed_ids) >= 1,
    'stories', coalesce((
      select jsonb_agg(jsonb_build_object('title', newest.title, 'slug', newest.slug,
                                          'language_code', newest.language_code)
                       order by newest.first_published_at desc)
      from (
        select stories.title, stories.slug, stories.language_code, stories.first_published_at
        from public.stories
        where stories.id = any (listed_ids)
        order by stories.first_published_at desc nulls last
        limit 12
      ) as newest
    ), '[]'::jsonb)
  );
end;
$$;

-- 3. The sitemap has the shorter address only.
CREATE OR REPLACE FUNCTION public.saved_search_paths() RETURNS TABLE(path text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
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
  ),
  repeating as (
    -- The few lists that repeat a shorter one, each checked once.
    select categories.slug, moods.slug as mood_slug
    from public.categories
    join public.genres on genres.slug = categories.slug
    cross join public.moods
    where public.saved_search_repeats_shorter(categories.slug, genres.slug, moods.slug)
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
    -- All three, unless the shorter address already holds the same works (S1-E5-45).
    select '/discover/' || story_genres.category_slug || '/' || story_genres.genre_slug || '/'
      || story_mood.slug
    from story_genres cross join unnest(story_genres.mood_slugs) as story_mood (slug)
    where not exists (select 1 from repeating
                      where repeating.slug = story_genres.genre_slug
                        and repeating.slug = story_genres.category_slug
                        and repeating.mood_slug = story_mood.slug)
  ) as combined (path);
$$;
