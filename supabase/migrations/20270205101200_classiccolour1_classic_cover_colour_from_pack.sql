-- Migration CLASSIC-COLOUR-1: a classic's Label cover can take a colour chosen in its load pack.
-- Robert, 17 Dec 2026, 17:15 UTC (classics loader thread): every scripture classic gets the darkest
-- cover colour, Ink (#2a0e33). Until now a classic's colour came only from its ID
-- (classic_cover_colour(), set by the stories_classic_cover trigger) and nothing could choose it.
-- Who calls it: the classics loader (scripts/classics/load-classic.sql, Step 3f) when a pack work
-- carries "cover_colour", on its first load and on a details_only re-run. It runs as the database
-- owner, so members, visitors and staff sessions can't call it.
-- What it calls next: nothing; it updates public.stories and writes no audit row itself (the
-- loader writes the audit row, as for every other step).

/**
 * set_classic_cover_colour(target_story_id, colour): gives a classic's drawn Label cover one of the
 * twelve new-look colours, in place of the colour picked from its ID.
 * Inputs: the classic's story ID and a colour key ('ink', 'violet', … 'pink').
 * Returns true when the cover changed, false when it already had that colour or isn't a classic's
 * drawn Label cover (an uploaded picture or a writer's story is never touched).
 * Errors: 22023 (invalid_parameter_value) for a colour outside the twelve, so a typo in a pack
 * stops the load instead of drawing a wrong cover.
 * Flow: loader Step 3f -> this -> stories row; the site draws the cover from cover_background.
 */
create or replace function public.set_classic_cover_colour(target_story_id uuid, colour text)
returns boolean
language plpgsql
set search_path to ''
as $$
declare
  changed_rows integer;
begin
  -- Step 1: only the twelve new-look colours (the same list as stories_cover_colours_are_in_the_palette).
  if colour is null or colour <> all (array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow',
       'green', 'turquoise', 'sky', 'blue', 'lilac', 'pink']) then
    raise exception 'A classic cover colour must be one of the twelve new-look colours, not %', colour
      using errcode = '22023';
  end if;

  -- Step 2: only a classic's first edition with a drawn Label cover, and only when the colour differs,
  -- so a second run changes nothing (and doesn't touch updated_at).
  update public.stories
  set cover_design = colour, cover_background = colour
  where stories.id = target_story_id
    and stories.classic_author_id is not null
    and stories.edition_of_story_id is null
    and stories.cover_kind = 'drawn'
    and stories.cover_style = 'label'
    and (stories.cover_background is distinct from colour or stories.cover_design is distinct from colour);
  get diagnostics changed_rows = row_count;
  return changed_rows > 0;
end;
$$;

comment on function public.set_classic_cover_colour(uuid, text) is
  'Internal: gives a classic''s Label cover a colour chosen in its load pack, such as Ink for scripture (CLASSIC-COLOUR-1; Robert, 17 Dec 2026). Called by the classics loader only.';

-- Only the database owner (the loader) may call it: never members, visitors or staff sessions.
revoke all on function public.set_classic_cover_colour(uuid, text) from public;
revoke all on function public.set_classic_cover_colour(uuid, text) from anon, authenticated, service_role;
