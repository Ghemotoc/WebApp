/**
 * atlasCardNames: the names a Story Atlas card on the story page shows (S1-E20-13).
 *
 * Pure functions, no React. Who calls it: StoryWorldLinks and AtlasCardPicture. What it calls:
 * nothing; tested in atlasCardNames.test.ts.
 */
import type { PlanArea, PublicPlan } from '@/features/atlas/api/publicPlan';

/** How many names a card shows before "and 6 more" (board R8-StoryPage). */
export const NAMES_ON_A_CARD = 3;

/**
 * The names in one part of a public plan, in the plan's order: the characters, or the entries of
 * the story's world. The plan holds only what this reader may see.
 *
 * @param plan - the public plan, as get_public_story_plan() answered it
 * @param area - the part of the plan
 * @returns the names; none for the map, the family tree and the timeline, which say what they hold
 */
export function namesInArea(plan: PublicPlan, area: PlanArea): string[] {
  if (area === 'characters') return plan.cast.characters.map((character) => character.name);
  if (area === 'bible') {
    return plan.sections.flatMap((section) => section.entries.map((entry) => entry.title));
  }
  return [];
}
