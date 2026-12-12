-- newlook_1b_cover_map: covers move to the twelve colours of the website new look.
--
-- Story: NEWLOOK-1b, the twelve cover colours (handover doc "Website new look: Builder handover",
-- Rules › Cover colours and "How each live colour moves"; board Q01-Covers). Robert, canvas
-- comments 4 Dec 2026, 19:00 UTC ("vibrant, never muted or dusty") and 19:39 UTC ("yes" to the
-- Builder); the colour map approved 4 Dec 2026, 21:13 UTC, with one change by Robert: the three
-- painted classics lose their artwork and take one of the twelve from their ID like every other
-- classic.
-- Who calls it: Supabase applies it with the other migrations (locally on `npx supabase db reset`,
-- on staging through the GitHub integration when main changes), so no SQL is run by hand.
-- What it changes, in this order (one transaction, so nobody sees a half-moved cover):
--   1. The two cover checks are dropped, so the rename in steps 3 and 4 can pass through keys of
--      both lists.
--   2. newlook_cover_colour(old_key) holds the approved map (kept for archived stories, see
--      archived_story_as_draft below). classic_cover_colour(story_id) picks from the twelve, in the order of
--      classicCoverColourKeys in src/components/covers/coverDesigns.ts; classic_cover_design() is
--      dropped (no classic keeps a painted backdrop) and the classic cover trigger only gives a
--      new classic its colour: there are no classic-only colours or designs any more.
--   3. Every classic's first edition with a drawn cover takes the colour its ID gives it.
--   4. Every other first edition with a drawn cover moves to the nearest new colour by the
--      approved map (CIEDE2000): plum and ink to Ink, violet to Violet, gold to Yellow, lilac and
--      blush to Pink, sky, sage and paper to Sky, crimson and candy to Raspberry, seaglass and
--      pistachio to Green, peach to Coral and linkblue to Blue. The plain designs are named after
--      their colour, so cover_design moves by the same map; patterns keep their design.
--      Language editions follow their first edition through the existing triggers
--      (stories_editions_follow_first, stories_edition_rules), so only first editions are
--      updated here. Uploaded covers and automatic covers store no colour and are not touched.
--   5. archived_story_as_draft() moves a drawn cover in an archived story by the same map, so a
--      story archived before the move can still be restored.
--   6. The checks come back with only the twelve colours and the twelve plain designs plus the
--      13 patterns, in the same order as coverDesigns.ts.
-- While it runs, two triggers are switched off: a recolour is not the writer choosing another
-- cover, so a cover staff hid stays hidden (stories_clear_hidden_presentation) and the story's
-- "last updated" date stays as it was (stories_set_updated_at). They are switched on again at
-- the end of the same transaction.

-- Step 1: drop the checks so old and new keys can both stand while rows move.
alter table public.stories drop constraint if exists stories_cover_design_is_approved;
alter table public.stories drop constraint if exists stories_cover_colours_are_in_the_palette;

/**
 * newlook_cover_colour: the new-look key an older cover colour or plain design moves to (the
 * approved map, the same as legacyColourMap in src/components/covers/coverDesigns.ts).
 *
 * Input: old_key, a colour or design key from before the new look (a new-look key or a pattern
 *   stays as it is).
 * Returns: the new key; null stays null. The three painted classics' designs become Ink, the
 *   colour nearest the plum under their backdrops (only an archived copy can still hold one).
 * Errors: none.
 * Where it fits: step 4 of this migration, and archived_story_as_draft() below, so a story
 *   archived before the move comes back in the new colours (ARCHIVE-1).
 */
create or replace function public.newlook_cover_colour(old_key text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case old_key
    when 'plum' then 'ink'
    when 'gold' then 'yellow'
    when 'lilac' then 'pink'
    when 'blush' then 'pink'
    when 'sage' then 'sky'
    when 'paper' then 'sky'
    when 'crimson' then 'raspberry'
    when 'seaglass' then 'green'
    when 'peach' then 'coral'
    when 'pistachio' then 'green'
    when 'candy' then 'raspberry'
    when 'linkblue' then 'blue'
    when 'classic_luceafarul' then 'ink'
    when 'classic_the_raven' then 'ink'
    when 'classic_goblin_market' then 'ink'
    else old_key
  end;
$$;
comment on function public.newlook_cover_colour(text) is
  'Internal: the new-look key an older cover colour or plain design moves to (NEWLOOK-1b, the map approved 4 Dec 2026).';

-- Step 2a: a classic's colour comes from the twelve. The same hash as before (the first 8 hex
-- digits of the ID's MD5), taken modulo 12, so it depends only on the ID.

/**
 * classic_cover_colour: the solid colour a classic's cover takes, always the same for that story.
 *
 * Input: story_id, the classic's ID.
 * Returns: one of the twelve new-look colours, in the order of classicCoverColourKeys in
 *   coverDesigns.ts (Ink, Violet, Raspberry, Coral, Orange, Yellow, Green, Turquoise, Sky, Blue,
 *   Lilac, Pink).
 * Errors: none.
 * Where it fits: called by the classic cover trigger and by step 3 below (NEWLOOK-1b; the map
 *   approved 4 Dec 2026, 21:13 UTC).
 */
create or replace function public.classic_cover_colour(story_id uuid)
returns text
language sql
immutable
set search_path = ''
as $$
  select (array['ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise',
                'sky', 'blue', 'lilac', 'pink'])[
    1 + (('x' || lpad(substr(md5(story_id::text), 1, 8), 16, '0'))::bit(64)::bigint % 12)::int];
$$;
comment on function public.classic_cover_colour(uuid) is
  'The solid colour a classic cover takes, one of the twelve new-look colours picked from the story ID so it never changes (NEWLOOK-1b, 4 Dec 2026).';

/**
 * stories_classic_cover: gives a new classic its cover.
 *
 * On insert: a first edition by the classics account with a drawn or automatic cover becomes a
 *   drawn Label cover in the colour its ID gives it, with Ink as the accent (a Label cover never
 *   draws its accent on a plain colour; one is stored so every drawn row has one).
 * Returns: the row to save.
 * Errors: none. The classic-only colours and designs are gone (NEWLOOK-1b), so there is nothing
 *   to keep off other accounts' stories any more.
 * Where it fits: runs before stories_zz_cover_style_fits (triggers run in name order), after
 *   stories_a_edition_rules has copied an edition's cover from its first edition.
 */
create or replace function public.stories_classic_cover()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  classic_colour text;
begin
  -- Step 1: only a new classic (a first edition, not an uploaded picture) gets its cover.
  if not public.is_classics_account(new.user_id) or new.edition_of_story_id is not null
      or new.cover_kind not in ('automatic', 'drawn') then
    return new;
  end if;

  -- Step 2: a plain Label cover in the colour from its ID (Robert, 26 Nov 2026 and 4 Dec 2026).
  classic_colour := public.classic_cover_colour(new.id);
  new.cover_kind := 'drawn';
  new.cover_style := 'label';
  new.cover_design := classic_colour;
  new.cover_background := classic_colour;
  new.cover_accent := 'ink';
  return new;
end;
$$;
comment on function public.stories_classic_cover() is
  'Gives a new classic a plain Label cover in one of the twelve new-look colours, picked from its ID (classic covers, 26 Nov 2026; NEWLOOK-1b, 4 Dec 2026).';

-- Step 2b: the trigger now only acts on a new row, so it fires on insert only.
drop trigger if exists stories_b_classic_cover on public.stories;
create trigger stories_b_classic_cover
  before insert on public.stories
  for each row execute function public.stories_classic_cover();
comment on trigger stories_b_classic_cover on public.stories is
  'Classic covers (26 Nov 2026; NEWLOOK-1b): a new classic gets a plain Label cover in the colour from its ID.';

-- Step 2c: no classic keeps a painted backdrop (Robert, 4 Dec 2026, 21:13 UTC).
drop function if exists public.classic_cover_design(text);

-- Steps 3 and 4 run with the two side-effect triggers off (see the header).
alter table public.stories disable trigger stories_clear_hidden_presentation;
alter table public.stories disable trigger stories_set_updated_at;

-- Step 3: every classic's drawn cover takes the colour from its ID. Only first editions are
-- changed; their language editions follow through stories_editions_follow_first.
update public.stories
set cover_style = 'label',
    cover_design = public.classic_cover_colour(stories.id),
    cover_background = public.classic_cover_colour(stories.id),
    cover_accent = 'ink'
where public.is_classics_account(stories.user_id)
  and stories.edition_of_story_id is null
  and stories.cover_kind = 'drawn';

-- Step 4: every other drawn first edition moves by the approved map. A plain design is named
-- after its colour, so it moves the same way; a pattern keeps its design.
update public.stories
set cover_design = public.newlook_cover_colour(stories.cover_design),
    cover_background = public.newlook_cover_colour(stories.cover_background),
    cover_accent = public.newlook_cover_colour(stories.cover_accent)
where not public.is_classics_account(stories.user_id)
  and stories.edition_of_story_id is null
  and stories.cover_kind = 'drawn';

alter table public.stories enable trigger stories_clear_hidden_presentation;
alter table public.stories enable trigger stories_set_updated_at;

/**
 * archived_story_as_draft: an archived story row as a private, unpublished story with a free
 * address (ARCHIVE-1), now also moving a drawn cover saved before the new look to the twelve.
 *
 * Input: archived_story, the story row as it was archived (jsonb).
 * Returns: the row to write back, as jsonb.
 * Errors: none.
 * Where it fits: archived_rows_for_restore() when a member brings an archived story back. Without
 *   the colour step, a story archived before NEWLOOK-1b would break the new colour checks.
 */
create or replace function public.archived_story_as_draft(archived_story jsonb)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select archived_story
    || jsonb_build_object('visibility', 'private', 'deleted_at', null, 'class_only', false,
         'class_space_id', null, 'classic_author_id', null, 'rank_badge_tag_ids', null,
         'first_published_at', null, 'last_chapter_published_at', null, 'title_hidden_at', null,
         'cover_hidden_at', null, 'slug', public.free_story_slug(archived_story ->> 'slug'))
    || case when exists (select 1 from public.writing_prompts
                         where writing_prompts.id = (archived_story ->> 'writing_prompt_id')::uuid)
         then '{}'::jsonb else jsonb_build_object('writing_prompt_id', null) end
    || case when archived_story ->> 'cover_kind' = 'upload'
         then jsonb_build_object('cover_kind', 'automatic', 'cover_tall_path', null,
                'cover_square_path', null)
         else '{}'::jsonb end
    -- NEWLOOK-1b: a drawn cover from before the new look takes its new colours.
    || case when archived_story ->> 'cover_kind' = 'drawn'
         then jsonb_build_object(
                'cover_design', public.newlook_cover_colour(archived_story ->> 'cover_design'),
                'cover_background', public.newlook_cover_colour(archived_story ->> 'cover_background'),
                'cover_accent', public.newlook_cover_colour(archived_story ->> 'cover_accent'))
         else '{}'::jsonb end;
$$;
comment on function public.archived_story_as_draft(jsonb) is
  'Internal: an archived story row as a private, unpublished story with a free address (ARCHIVE-1); a drawn cover from before the new look takes its new colours (NEWLOOK-1b).';

-- Step 6: the checks list only the new keys, in the same order as coverDesigns.ts.
alter table public.stories add constraint stories_cover_design_is_approved check (
  cover_design is null or cover_design = any (array[
    'ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise', 'sky',
    'blue', 'lilac', 'pink',
    'stripes', 'dots', 'grid', 'waves', 'starry', 'sparkles', 'twotone',
    'arches', 'rings', 'forestwaves',
    'blushdots', 'skylines', 'goldgrid'
  ])
);
comment on constraint stories_cover_design_is_approved on public.stories is
  'A drawn cover uses one of the designs the app can draw (src/components/covers/coverDesigns.ts): the twelve new-look colours and the 13 patterns (NEWLOOK-1b, 4 Dec 2026).';

alter table public.stories add constraint stories_cover_colours_are_in_the_palette check (
  (cover_background is null or cover_background = any (array[
    'ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise', 'sky',
    'blue', 'lilac', 'pink']))
  and (cover_accent is null or cover_accent = any (array[
    'ink', 'violet', 'raspberry', 'coral', 'orange', 'yellow', 'green', 'turquoise', 'sky',
    'blue', 'lilac', 'pink']))
);
comment on constraint stories_cover_colours_are_in_the_palette on public.stories is
  'A drawn cover uses the twelve new-look colours (Robert, 4 Dec 2026; NEWLOOK-1b).';

-- Nobody calls these directly: the trigger and the restore run them as their owner.
revoke all on function public.newlook_cover_colour(text) from public, anon, authenticated;
revoke all on function public.archived_story_as_draft(jsonb) from public, anon, authenticated;
revoke all on function public.classic_cover_colour(uuid) from public, anon, authenticated;
revoke all on function public.stories_classic_cover() from public, anon, authenticated;
