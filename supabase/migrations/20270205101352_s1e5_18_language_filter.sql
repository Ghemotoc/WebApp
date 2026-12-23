/*
 * Migration: the Language filter lists its languages again (story S1-E5-18; found on the live site
 * on 23 Dec 2026).
 *
 * Why: story_languages_written_in() copied the whole row of every story in the library, joined the
 * library to itself without an index and then asked three functions about each story. With about
 * 19,000 classics it passed the database's 3 second limit every time, so the filter in Search, on
 * See all pages and in Settings offered only "Any language". most_used_story_languages(), which
 * fills a writer's empty language field, had the same shape.
 *
 * What changes, always with the same answers as before:
 *   1. readable_language_editions() is new and internal. It holds the one rule both functions share:
 *      which stories, in which languages, this reader can open. It reads only IDs and codes.
 *   2. story_languages_written_in() and most_used_story_languages() read it.
 * No table, policy or grant for members changes, and the 3 second limit stays.
 *
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result:
 * src/features/discovery/api/writtenLanguages.ts and src/features/writing/api/mostUsedLanguages.ts.
 * Guarded by supabase/tests/database/608-language-filter.test.sql.
 */

/**
 * readable_language_editions: every story this reader can find in the public lists, once for each
 * language it can be read in (S1-E5-18; the rule is S1-E3-01's and TRANSLATE-1a's).
 *
 * Returns: the story's ID and its language code, each story once.
 * Errors: none. Internal: only the two functions below call it. It calls listed_story_ids(), which
 * holds the reader's rules (rating, blocks, country, moderation, class and private stories).
 */
create function public.readable_language_editions()
returns table (story_id uuid, language_code text)
language sql
stable
security definer
set search_path to ''
as $$
  -- Step 1: the stories this reader finds. A story in several languages is in this list once.
  with shown as materialized (
    select stories.id, stories.language_code, stories.edition_of_story_id
    from public.listed_story_ids('popular', null, null, null, null) as listed
    join public.stories on stories.id = listed.story_id
  ),
  -- Step 2: the other languages of those stories, through the index on edition_of_story_id. Few
  -- stories have any, so the slower checks in step 3 are asked about few stories.
  other_editions as (
    select editions.id, editions.language_code
    from shown
    join public.stories as editions
      on editions.edition_of_story_id = coalesce(shown.edition_of_story_id, shown.id)
    where editions.deleted_at is null and editions.id <> shown.id
    union
    -- The first edition, when the list shows one of its translations.
    select first_editions.id, first_editions.language_code
    from shown
    join public.stories as first_editions on first_editions.id = shown.edition_of_story_id
    where first_editions.deleted_at is null
  )
  -- Step 3: the shown stories need no second check, because listed_story_ids() has just made it
  -- (a readable chapter, not removed by moderators). The others are checked here.
  select shown.id, shown.language_code from shown
  union
  select other_editions.id, other_editions.language_code from other_editions
  where public.story_has_readable_chapter(other_editions.id)
    and not public.is_moderated_away('story', other_editions.id);
$$;

comment on function public.readable_language_editions() is
  'Internal: every story this reader can find, once for each language it can be read in (S1-E5-18).';
revoke all on function public.readable_language_editions() from public, anon, authenticated;

/**
 * story_languages_written_in: the languages a reader's language filter offers (S1-E3-01; Robert,
 * 26 Nov 2026: "Only the languages currently written in").
 *
 * Returns: each language code once, in code order. Errors: none.
 * Who calls it: writtenLanguages.ts, for visitors and members.
 */
create or replace function public.story_languages_written_in()
returns setof text
language sql
stable
security definer
set search_path to ''
as $$
  select distinct editions.language_code
  from public.readable_language_editions() as editions
  order by editions.language_code;
$$;

/**
 * most_used_story_languages: the ten languages most stories are written in, for a writer's empty
 * language field (RTL-2; Robert, 30 Nov 2026).
 *
 * Returns: up to ten codes, most used first. Errors: none.
 * Who calls it: mostUsedLanguages.ts, for members.
 */
create or replace function public.most_used_story_languages()
returns setof text
language sql
stable
security definer
set search_path to ''
as $$
  -- Each story counts once in each language it can be read in.
  select editions.language_code
  from public.readable_language_editions() as editions
  group by editions.language_code
  order by count(*) desc, editions.language_code
  limit 10;
$$;
