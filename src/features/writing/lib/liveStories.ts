/**
 * liveStoriesFor: the writer's stories that aren't deleted, filtered by status (S1-E3-05), for
 * "Story by story" on Writing and for the page's own counts (NEWLOOK-7a, board D01).
 *
 * Who calls it: StoryByStory and YourWritingPage. What it calls: nothing.
 */
import type { MyStory } from '../api/stories';

/** The status filter's choices: everything, Ongoing or Completed (S1-E3-05). */
export type StatusFilter = 'all' | 'ongoing' | 'completed';

/**
 * The live stories that match the filter.
 *
 * @param stories - every story the writer has, deleted ones included
 * @param filter - the chosen status
 * @returns the stories to list, in the order they came
 */
export function liveStoriesFor(stories: MyStory[], filter: StatusFilter): MyStory[] {
  return stories.filter(
    (story) => story.deletedAt === null && (filter === 'all' || story.completionStatus === filter),
  );
}
