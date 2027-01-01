/**
 * storiesInPlanOrder: the writer's stories in the order their plans were edited, the newest first.
 *
 * Who calls it: AtlasHomePage (the shelves, story 6.1) and NewCharacterPage (S1-E21-10). It calls
 * nothing; my_story_plans() sorts the plans.
 */
import type { MyStory } from '@/features/writing/api/stories';

import type { StoryPlanSummary } from '../api/storyPlanList';

/** One story with its plan. */
export interface PlannedStory {
  story: MyStory;
  plan: StoryPlanSummary;
}

/**
 * Joins each plan to its story, keeping the database's order.
 *
 * @param stories - the writer's stories (deleted ones are left out)
 * @param plans - the plans, the newest edit first
 * @returns the stories with their plans, in the plans' order
 */
export function storiesInPlanOrder(stories: MyStory[], plans: StoryPlanSummary[]): PlannedStory[] {
  const items: PlannedStory[] = [];
  for (const plan of plans) {
    const story = stories.find((candidate) => candidate.slug === plan.slug);
    if (story !== undefined && story.deletedAt === null) items.push({ story, plan });
  }
  return items;
}
