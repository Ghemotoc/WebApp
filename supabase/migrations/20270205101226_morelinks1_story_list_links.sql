-- MORELINKS-1: a story page links to its own saved-search pages ("More like this: Sad poems and
-- verse"), so readers and search engines reach every list the story belongs to (Robert, 17 Dec
-- 2026, proposal 4 of the genres and tags doc: "Google finds them because each story page links
-- to its own combinations ('More sad poems') and the sitemap lists them").
--
-- What it adds: story_list_links(story_slug), the saved searches (SAVED-1) a story's own labels
-- make and that are listed for search engines: its form with each of its moods, its form with its
-- first genre open to every age, and its form, that genre and its first mood. At most four.
--
-- Who calls it: src/features/reading/api/storyListLinks.ts (the story page's "More like this").
-- What it calls next: saved_search_head(), so a link appears only where the page is listed (from
--   one searchable story; SAVED-1), with the same rule as the sitemap.
-- Security: security definer, like saved_search_head(), but it answers only for a story search
--   engines may list (story_is_searchable(): published, public, by a writer 16 or over, rated
--   Young Adult or Adult, or a classic), the stories every visitor may already read. Any other
--   story gives no links. The labels describe the story, never a person. No table, policy or
--   personal data is added.
-- Tests: supabase/tests/database/551-morelinks1-story-list-links.test.sql.

/**
 * story_list_links: the saved-search pages a story's labels lead to.
 * Input: story_slug, the story's public address.
 * Returns: rows (category_slug, genre_slug, mood_slug), each null where the search leaves the
 *   filter out, in the order the page shows them: the form with each mood, the form with the
 *   genre, then the form, genre and first mood. Only combinations whose page is listed
 *   (saved_search_head(…)->>'is_listed'); none for an unknown story or one search engines may
 *   not list (story_is_searchable()).
 * Errors: none.
 * Where it fits: the story page asks once per visit, after the page itself has loaded.
 */
create or replace function public.story_list_links(story_slug text)
returns table (category_slug text, genre_slug text, mood_slug text)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  story_form text;
  story_genre text;
  story_moods text[];
begin
  -- Step 1: the story's form, first genre open to every age and moods, only for a story search engines may list.
  select categories.slug,
         (select genres.slug from unnest(stories.genre_slugs) with ordinality as picked (slug, place)
          join public.genres on genres.slug = picked.slug and genres.minimum_rating = 'all_ages'
          order by picked.place limit 1),
         coalesce(stories.mood_slugs, '{}')
  into story_form, story_genre, story_moods
  from public.stories
  join public.categories on categories.id = stories.category_id
  where stories.slug = story_slug
    and public.story_is_searchable(stories.id)
  order by stories.created_at
  limit 1;
  if story_form is null then return; end if;

  -- Step 2: the candidates in the page's order, each kept only where its page is listed.
  return query
  with candidates (place, category_slug, genre_slug, mood_slug) as (
    select picked.place, story_form, null::text, picked.slug
    from unnest(story_moods) with ordinality as picked (slug, place)
    union all
    select 10, story_form, story_genre, null::text where story_genre is not null
    union all
    select 11, story_form, story_genre, story_moods[1]
    where story_genre is not null and cardinality(story_moods) >= 1
  )
  select candidates.category_slug, candidates.genre_slug, candidates.mood_slug
  from candidates
  where coalesce((public.saved_search_head(
          concat_ws('/', candidates.category_slug, candidates.genre_slug, candidates.mood_slug))
          ->> 'is_listed')::boolean, false)
  order by candidates.place;
end;
$$;

comment on function public.story_list_links(text) is
  'The listed saved-search pages a story''s form, first genre and moods lead to, for its "More like this" links (MORELINKS-1).';

revoke all on function public.story_list_links(text) from public;
grant execute on function public.story_list_links(text) to anon, authenticated;
