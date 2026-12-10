-- NEWLOOK-8a: the counts beside the Story Atlas sections (boards E21 to E34: "Characters 10",
-- "Relationships 11", "Story world 11", "Storyline 16", "Ideas 6", "Readers 3 on").
--
-- One read-only function for the writer's own story. It counts what each section's page shows:
-- the book's characters, relationships, world entries and open ideas (its own and the series'
-- ones it shares, through the book_* helpers the pages use), its live chapters (the Storyline
-- board's cards) and how many areas readers can see. Numbers only: no names, no text, never the
-- user ID (rule 15). Numbered 100954 because main's ADS PR #810 holds 100953.
-- Who calls it: src/features/atlas/api/sectionCounts.ts (useAtlasSectionCounts, AtlasSectionNav).

/**
 * atlas_section_counts(story_slug): how many things each Story Atlas section holds.
 *
 * Input: the address of one of the caller's live stories.
 * Returns: {"outcome":"ok","characters":n,"relationships":n,"world":n,"storyline":n,"ideas":n,
 *   "readers":n}, or {"outcome":"not_found"} when the story isn't the caller's live story.
 * Errors: insufficient_privilege when nobody is signed in.
 * Flow: AtlasSectionNav → this → book_characters(), book_relationships(), book_bible_entries(),
 * book_ideas(), chapters and story_plans.public_areas.
 */
create or replace function public.atlas_section_counts(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  target_story_id uuid;
begin
  -- Step 1: a signed-in writer and their own live story (the same gate as story_plan()).
  if caller_id is null then
    raise exception 'Sign in to see your plan.' using errcode = 'insufficient_privilege';
  end if;
  target_story_id := public.my_live_story_id(story_slug);
  if target_story_id is null then
    return jsonb_build_object('outcome', 'not_found');
  end if;

  -- Step 2: one count per section, each read the way its own page reads it.
  return jsonb_build_object(
    'outcome', 'ok',
    'characters', (select count(*) from public.book_characters(target_story_id)),
    'relationships', (select count(*) from public.book_relationships(target_story_id)),
    'world', (select count(*) from public.book_bible_entries(target_story_id)),
    -- The Storyline board shows one card per live chapter.
    'storyline', (
      select count(*) from public.chapters
      where chapters.story_id = target_story_id and chapters.deleted_at is null
    ),
    -- Ideas still open: a note marked done leaves the count (it stays on the page under Done).
    'ideas', (
      select count(*) from public.book_ideas(target_story_id) as ideas where ideas.done_at is null
    ),
    -- How many areas readers can see ("3 on"); 0 when the plan is fully private.
    'readers', coalesce((
      select cardinality(story_plans.public_areas) from public.story_plans
      where story_plans.story_id = target_story_id
    ), 0)
  );
end;
$$;

comment on function public.atlas_section_counts(text) is
  'How many things each Story Atlas section of one of the caller''s live stories holds: characters, relationships, world entries, chapters, open ideas and areas readers see (NEWLOOK-8a, boards E21 to E34).';

-- Only signed-in members call it; the function itself checks the story is theirs.
revoke all on function public.atlas_section_counts(text) from public, anon;
grant execute on function public.atlas_section_counts(text) to authenticated;
