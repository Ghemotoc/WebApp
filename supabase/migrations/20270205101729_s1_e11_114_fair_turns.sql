-- Migration: in Guess the title, members' stories take fair turns (story S1-E11-114).
-- What it does: pick_member_passage() shuffled the stories first and then joined them with the writers
--   and the chapters. Postgres may join in any order it likes, so the shuffle could get lost, and then
--   the same story came up every time. Now each story gets a random number (luck), and the LAST step
--   sorts by it, so the order holds whatever way Postgres joins.
-- Nothing else changes: the same stories, the same paragraphs and the same rules for who may see them.
-- The switch guess_game_members stays off.
-- Tested in: supabase/tests/database/777-members-in-the-guess-game.test.sql.

/**
 * pick_member_passage: one paragraph that a member agreed to show, for the person looking now.
 * Inputs: wanted_language; skip_slug, the story shown now. Returns: the same shape as
 *   pick_classic_passage(), plus is_member and chapter_id (for the Report button), and with an empty list
 *   of choices, which game_passage() fills; null when nothing fits.
 * Who sees it: rating and blocks, both ways, are asked for the person looking. Every story has the same
 *   chance, however many paragraphs it has.
 */
create or replace function public.pick_member_passage(wanted_language text, skip_slug text)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select jsonb_build_object(
      'passage', picked.passage,
      'story_slug', shuffled.slug,
      'story_title', shuffled.title,
      'author', public.display_name(profiles.handle, profiles.pen_name),
      'chapter_code', picked.chapter_code,
      'chapter_title', picked.chapter_title,
      'chapter_id', picked.chapter_id,
      'is_member', true,
      'choices', '[]'::jsonb)
  from (
    -- Step 1: the stories with a yes, each with a random number. "offset 0" keeps Postgres from asking
    -- every rule below of every story before it sorts.
    select stories.*, random() as luck from public.stories
    where stories.language_code = wanted_language
      and stories.slug is distinct from skip_slug
      and exists (select 1 from public.guess_game_picks where guess_game_picks.story_id = stories.id)
    order by luck offset 0
  ) as shuffled
  join public.profiles on profiles.id = shuffled.user_id
  join public.stories as story on story.id = shuffled.id
  -- Step 2: one of its picked paragraphs, read from the chapter now.
  cross join lateral (
    select * from public.guess_game_picks_now(story) order by random() limit 1
  ) as picked
  -- Step 3: the story's rule, then the rule for the person looking.
  where public.guess_game_story_fits(story)
    and public.visitor_may_open_rating(story.rating)
    and not public.is_blocked_with(story.user_id)
  -- Step 4: the lowest number wins. The order is asked for here too, because a join may change the
  -- order of step 1, and then the same story would come up every time.
  order by shuffled.luck
  limit 1;
$$;
