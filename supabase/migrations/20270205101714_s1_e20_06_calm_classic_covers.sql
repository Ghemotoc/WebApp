/*
 * Migration: the covers the site colors by itself no longer use the strong blue (S1-E20-06,
 * 2 Jan 2027, board R5-CoversFaces).
 *
 * Why: a classic takes one of the cover colors from its ID. The strong blue (#1C51FF) stood out
 * from the rest of a row, so rows of covers looked restless.
 *
 * What changes: classic_cover_colour() never answers 'blue'. An ID that used to get blue takes one
 * of the other eleven, from a second part of the same ID; every other classic keeps its color.
 * The classics already stored in blue move once, with their other languages. A cover a writer
 * chose stays as it is, and writers can still pick blue.
 *
 * What stays: the "last updated" date of a moved classic, and a cover that moderators hid.
 * Who runs it: Supabase's GitHub integration when main changes. Who calls the function: the
 * stories_classic_cover trigger. Guarded by supabase/tests/database/771-calm-classic-covers.test.sql.
 */

/**
 * classic_cover_colour(story_id): the color of a classic's cover, the same for that ID every time.
 * Input: the story ID. Returns one of eleven color keys (every cover color but 'blue').
 * Errors: none; a null ID gives null.
 * Flow: a new classic -> stories_classic_cover() -> this -> stories.cover_background.
 */
create or replace function public.classic_cover_colour(story_id uuid)
returns text
language sql
immutable
set search_path to ''
as $$
  -- The first eight characters of the ID's hash pick from the twelve, as before, so classics that
  -- were not blue keep their color. Where that pick is blue (the tenth), the next eight characters
  -- pick again from the other eleven.
  select case
    when ('x' || lpad(substr(md5(story_id::text), 1, 8), 16, '0'))::bit(64)::bigint % 12 <> 9
    then (array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise',
                'sky', 'blue', 'lilac', 'pink'])[
      1 + (('x' || lpad(substr(md5(story_id::text), 1, 8), 16, '0'))::bit(64)::bigint % 12)::int]
    else (array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise',
                'sky', 'lilac', 'pink'])[
      1 + (('x' || lpad(substr(md5(story_id::text), 9, 8), 16, '0'))::bit(64)::bigint % 11)::int]
  end;
$$;

comment on function public.classic_cover_colour(uuid) is
  'The solid color a classic cover takes, picked from the story ID so it never changes: one of the cover colors, never the strong blue (NEWLOOK-1b, 4 Dec 2026; S1-E20-06).';

-- Move the classics already stored in blue. The two triggers are off for this one change: the
-- "last updated" date must not move, and a cover that moderators hid must stay hidden.
alter table public.stories disable trigger stories_clear_hidden_presentation;
alter table public.stories disable trigger stories_set_updated_at;

-- Only a first edition of the classics account, with a drawn Label cover in blue; the trigger
-- stories_editions_follow_first gives its other languages the same cover. A classic whose load
-- pack chose a color of its own is not in blue, so it isn't touched.
update public.stories
set cover_design = public.classic_cover_colour(id),
    cover_background = public.classic_cover_colour(id)
where public.is_classics_account(user_id)
  and edition_of_story_id is null
  and cover_kind = 'drawn'
  and cover_style = 'label'
  and cover_design = 'blue'
  and cover_background = 'blue';

alter table public.stories enable trigger stories_set_updated_at;
alter table public.stories enable trigger stories_clear_hidden_presentation;
