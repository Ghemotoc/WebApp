/**
 * useRefreshSectionCounts: reads the Atlas menu's numbers again after a change (story S1-E17-36).
 *
 * The menu stands beside every Atlas page, so a character, an entry, an event or a note added on
 * the page has to show in the menu at once, not on the next page.
 * Who calls it: useStoryCast, useStoryBible, useStoryline, useStoryIdeas, useRelationshipChangers
 * and usePlanVisibility, after each change. What it calls: the counts' query key.
 */
import { useQueryClient } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';

import { atlasSectionCountsQueryKey } from '../api/sectionCounts';

/**
 * Prepares the refresh.
 *
 * @param slug - the story's address
 * @returns a function that reads the story's counts again
 */
export function useRefreshSectionCounts(slug: string): () => Promise<void> {
  const { userId } = useSession();
  const queryClient = useQueryClient();
  return async () =>
    queryClient.invalidateQueries({ queryKey: atlasSectionCountsQueryKey(userId, slug) });
}
