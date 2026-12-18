-- STORYLABELS-1: a story page's search words come from the labels its writer picked (Robert,
-- 17 Dec 2026: "implement all other proposals", proposal 5 of the doc "SEO: how genres, tags and
-- categories get found": stories are found through their own pages, whose title, description
-- and structured data come from their form, genres, moods and tags; templates only, no AI).
--
-- What it does:
--   1. story_genre_name() names the story's first genre (stories.genre_slugs, S1-E3-01) in the
--      story's language, and falls back to its first recommended tag as before (CALM-9s). That
--      name fills the story statement ("Read for free [Title], a romance story by …"), the
--      page's <title> ("[Title] by [writer], Romance, [site]") and the JSON-LD genre.
--   2. story_search_tags() lists the story's genres, then its moods (MOODS-1), then its
--      approved tags, at most ten, each in the story's language: the keywords meta tag and the
--      JSON-LD keywords ("Romance, Sad, Hopeful, set in Romania").
-- Who calls it: get_link_preview() only (server/link-preview.ts writes the page's head; the app's
--   story footer reads the same answer through src/features/reading/api/storyStatement.ts).
-- What it calls next: the genres, moods, tags and tag_names tables.
-- Signatures are unchanged, so get_link_preview() needs no change.

/**
 * story_names_in_romanian: whether a story's labels are named in Romanian (the genres and moods
 *   tables hold a Romanian and an English name; every other language reads the English one).
 * Input: the story's language code, two- or three-letter (RTL-2). Returns: true for Romanian.
 * Errors: none. Where it fits: story_genre_name() and story_search_tags().
 */
create or replace function public.story_names_in_romanian(story_language text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select lower(coalesce(story_language, '')) in ('ro', 'ron', 'rum', 'mo', 'mol');
$$;
comment on function public.story_names_in_romanian(text) is
  'STORYLABELS-1: true when a story''s genres and moods are named in Romanian (its language is Romanian).';
revoke all on function public.story_names_in_romanian(text) from public, anon, authenticated;

/**
 * story_genre_name: the genre a story page names (CALM-9s; STORYLABELS-1).
 * Input: the story and its language. Returns: the name of its first genre in the story's
 *   language; without a genre, its first approved recommended tag (in the story's language when
 *   the tag has a name in it); null with neither.
 * Errors: none. Where it fits: get_link_preview() only.
 */
create or replace function public.story_genre_name(target_story_id uuid, story_language text)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    -- Step 1: the writer's first genre (S1-E3-01), the words people search with.
    (select case when public.story_names_in_romanian(story_language) then genres.name_ro
                 else genres.name_en end
     from public.stories
     join public.genres on genres.slug = stories.genre_slugs[1]
     where stories.id = target_story_id),
    -- Step 2: otherwise the first recommended tag, as before (CALM-9s).
    (select coalesce(
              (select tag_names.name from public.tag_names
               where tag_names.tag_id = tags.id and tag_names.language_code = story_language
               limit 1),
              tags.name)
     from public.story_tags
     join public.tags on tags.id = story_tags.tag_id
     where story_tags.story_id = target_story_id
       and tags.status = 'approved' and tags.is_recommended
     order by story_tags.created_at, tags.name
     limit 1));
$$;
comment on function public.story_genre_name(uuid, text) is
  'CALM-9s, STORYLABELS-1: a story''s first genre in its language, else its first approved recommended tag: the genre in its footer sentence, page title and JSON-LD.';
-- Only get_link_preview() calls it; nobody calls it straight from the app.
revoke all on function public.story_genre_name(uuid, text) from public, anon, authenticated;

/**
 * story_search_tags: a story's search keywords (S1-E11-36; STORYLABELS-1): its genres in the
 *   writer's order, then its moods, then its approved tags in the order they were added, each
 *   in the story's language, at most ten, no name twice.
 * Input: the story and its language. Returns: a JSON array of names ('[]' with none).
 * Errors: none. Where it fits: get_link_preview() only (the keywords meta tag and JSON-LD).
 */
create or replace function public.story_search_tags(target_story_id uuid, story_language text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with labels as (
    -- Step 1: the genres, in the order the writer picked them.
    select case when public.story_names_in_romanian(story_language) then genres.name_ro
                else genres.name_en end as name,
           1 as source, picked.position as place
    from public.stories
    cross join lateral unnest(stories.genre_slugs) with ordinality as picked (slug, position)
    join public.genres on genres.slug = picked.slug
    where stories.id = target_story_id
    union all
    -- Step 2: the moods (MOODS-1), in the writer's order.
    select case when public.story_names_in_romanian(story_language) then moods.name_ro
                else moods.name_en end,
           2, picked.position
    from public.stories
    cross join lateral unnest(stories.mood_slugs) with ordinality as picked (slug, position)
    join public.moods on moods.slug = picked.slug
    where stories.id = target_story_id
    union all
    -- Step 3: the approved tags, as before (in the story's language when the tag has a name in it).
    select coalesce(
             (select tag_names.name from public.tag_names
              where tag_names.tag_id = tags.id and tag_names.language_code = story_language
              limit 1),
             tags.name),
           3, row_number() over (order by story_tags.created_at)
    from public.story_tags
    join public.tags on tags.id = story_tags.tag_id
    where story_tags.story_id = target_story_id and tags.status = 'approved'
  ),
  -- Step 4: each name once (a tag that repeats a genre's name is left out), in order.
  first_of_each as (
    select distinct on (lower(labels.name)) labels.name, labels.source, labels.place
    from labels
    where labels.name is not null and btrim(labels.name) <> ''
    order by lower(labels.name), labels.source, labels.place
  )
  select coalesce(jsonb_agg(chosen.name order by chosen.source, chosen.place), '[]'::jsonb)
  from (select * from first_of_each order by source, place limit 10) as chosen;
$$;
comment on function public.story_search_tags(uuid, text) is
  'S1-E11-36, STORYLABELS-1: a story''s genres, moods and approved tags in its language, at most ten, for link previews and search keywords.';
-- Only get_link_preview() calls it; nobody calls it straight from the app.
revoke all on function public.story_search_tags(uuid, text) from public, anon, authenticated;
