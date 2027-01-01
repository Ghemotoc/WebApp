/**
 * sharedAreaIcons: the line icon of each part of a plan that a writer can share with readers.
 *
 * Why its own file: the story page's cards and the links in Contents show the same icons, so they
 * are written once. Who uses it: StoryWorldLinks and ContentsWorldLinks. What it calls: nothing.
 */
import type { ActionIconName } from '@/components/icons/ActionIcon';
import type { PlanArea } from '@/features/atlas/api/publicPlan';

/** Each part's icon, by the part's name in the database. */
export const sharedAreaIcons: Record<PlanArea, ActionIconName> = {
  characters: 'people',
  relationship_map: 'link',
  family_tree: 'people',
  bible: 'globe',
  timeline: 'clock',
};
