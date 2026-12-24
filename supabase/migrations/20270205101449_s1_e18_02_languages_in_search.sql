/**
 * Every open language gets its own addresses in search (story S1-E18-02; Robert, 24 Dec 2026).
 *
 * Before this, search engines were told only about the languages written on an open market's own
 * list. Romania's list says Romanian and English, so opening Swedish would have answered "not found"
 * at "/sv", and a language no market lists, such as German, would have had no page anywhere.
 * What changes:
 *   1. website_places(): an open market also offers every open interface language.
 *   2. saved_search_head(): the genre's and the mood's name in every language that has one
 *      (S1-E18-16), so a page such as "/sv/discover/poetry/sad" has its title in Swedish.
 * While a language is closed nothing changes. No table, policy or grant changes: both functions keep
 * their inputs, their output columns and who may call them.
 * Who calls them: server/website-head.ts and server/open-languages.ts, server/saved-search-head.ts,
 * the website's language menu, sitemap_entries() and sitemap_guide_entries().
 */

-- 1. -------------------------------------------------------------------------------------------
/**
 * website_places: which languages the website can be read in, market by market.
 *
 * @returns one row per market: its country code; the languages its pages can be read in, and the
 *   ones search engines are told about. An open market has its own languages first, in its own
 *   order, then every other open interface language by code; only open languages are listed. A
 *   closed market keeps its own languages and lists none.
 * Errors: none.
 * Where it fits: no address names a country (LANG-1), so one open market is enough for a language
 *   to have pages. Anyone may call it: which languages exist is public, and nothing in it is
 *   personal.
 */
create or replace function public.website_places()
returns table (country_code text, languages text[], listed_languages text[])
language sql
stable
security definer
set search_path = ''
as $$
  with offered as (
    -- Step 1: a market's own languages, then, while it is open, the open languages it doesn't name.
    select markets.country_code, markets.is_open,
      markets.languages || case when markets.is_open then coalesce((
        select array_agg(languages.code order by languages.code)
        from public.languages
        where languages.is_interface and languages.status = 'open'
          and not (languages.code = any (markets.languages))
      ), array[]::text[]) else array[]::text[] end as languages
    from public.markets
  )
  -- Step 2: of those, the open ones are the ones search engines hear about.
  select offered.country_code, offered.languages,
    case when offered.is_open then coalesce((
      select array_agg(spoken.language_code order by spoken.position)
      from unnest(offered.languages) with ordinality as spoken (language_code, position)
      join public.languages on languages.code = spoken.language_code
      where languages.status = 'open'
    ), array[]::text[]) else array[]::text[] end
  from offered
  order by offered.country_code;
$$;

comment on function public.website_places() is
  'The languages the website can be read in, market by market, and the ones search engines are told about: every open interface language once a market is open (S1-E18-02; LOCALISE-1).';

-- 2. -------------------------------------------------------------------------------------------
/**
 * saved_search_head: what a saved-search page's first HTML and head may say (SAVED-1).
 *
 * Input: list_key, the address after "/discover/" ("poetry/sad").
 * Returns: null when the address is no saved search (saved_search_parts()); otherwise the page's
 *   filters, their names, the number of stories search engines may list and the newest 12. New
 *   here: genre_names and mood_names, the names in the languages besides English and Romanian, by
 *   language code ({"sv": "Ledsen"}); null when the page has no such filter.
 * Errors: none. Security definer: it returns only what the public pages show.
 * Where it fits: server/saved-search-head.ts asks it once per page view, with the anon key.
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
