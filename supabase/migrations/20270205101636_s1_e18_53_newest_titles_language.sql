-- s1_e18_53_newest_titles_language: the newest stories of a list say which language they are in
-- (S1-E18-53; Leo, SEO, 1 January 2027).
--
-- Why: the sentence under a list page in Google names its newest stories. An English page should name
-- English ones, so the page's server needs each story's language.
-- What changes: two functions add 'language_code' to each of their newest stories. Nothing else does:
-- no table, no row, and the same stories in the same order.
-- Who calls them: server/list-page-head.ts and server/saved-search-head.ts, as a visitor.

/**
 * story_list_search_head: what search engines may read about a category, tag, genre or mood page
 * (SEO-FIX-5; as of S1-E18-39). New in S1-E18-53: each newest story's language.
 *
 * Inputs: the kind of list and its key. Returns: the head as JSON, or null for no such list.
 * Errors: none. Who may use it: everybody; it names only stories that search engines may list.
 */
create or replace function public.story_list_search_head(list_kind text, list_key text)
returns jsonb
language plpgsql stable security definer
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
    listed_ids := public.searchable_stories_among(array(
      select stories.id from public.stories where stories.category_id = found_category_id));
  elsif list_kind = 'tag' then
    select tags.id, tags.name into found_tag_id, found_tag_name
    from public.tags
    -- Only an approved tag: a waiting one is seen by its writer alone, a rejected one by nobody
    -- (CMS-1e).
    -- S1-E18-19: an address with the other English spelling finds the tag too; the name in the
    -- answer is the tag's own, so the server forwards "/discover/t/Humour" to it.
    -- S1-E18-39: so does the address of a tag that was joined into this one ("/discover/t/iarnă").
    where (tags.normalised_name = any (public.english_spellings(public.normalise_tag(list_key)))
        or tags.id = public.joined_tag_id(list_key))
      and tags.status = 'approved'
    order by tags.normalised_name = public.normalise_tag(list_key) desc,
      tags.normalised_name = any (public.english_spellings(public.normalise_tag(list_key))) desc
    limit 1;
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

comment on function public.story_list_search_head(text, text) is
  'What search engines may read about a category, tag, genre or mood page: its name, count and newest stories with their language; for everybody, only stories search engines may list (S1-E18-53).';

/**
 * saved_search_head: the same for a saved search, "/discover/poetry/sad" (SAVED-1; as of S1-E18-02).
 * New in S1-E18-53: each newest story's language.
 *
 * Inputs: the address after "/discover/". Returns: the head as JSON, or null for no such search.
 * Errors: none. Who may use it: everybody; it names only stories that search engines may list.
 */
create or replace function public.saved_search_head(list_key text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  filters record;
  listed_ids uuid[];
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
  -- Step 3: the names, the count and the newest stories.
  return jsonb_build_object(
    'kind', 'saved',
    'key', concat_ws('/', filters.category_slug, filters.genre_slug, filters.mood_slug),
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

comment on function public.saved_search_head(text) is
  'What search engines may read about a saved search page: its filters, count and newest stories with their language; for everybody, only stories search engines may list (S1-E18-53).';
