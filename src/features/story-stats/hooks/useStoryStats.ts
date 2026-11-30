/**
 * useStoryStats: the numbers of the Story stats page for one story or every story, for a period
 * (story PREMIUM-4; boards D22 and D23).
 *
 * Who calls it: ../components/StoryStatsPage.tsx. What it calls: api/storyStats.ts →
 * story_stats(), which lets only the writer read them.
 */
import { keepPreviousData, useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchStoryStats, type StoryStatsRequest } from '../api/storyStats';

/**
 * Reads the numbers; the last ones stay on screen while a new period loads.
 *
 * @param request - the story and period, or null while "Two dates" lacks a date
 * @returns stats (undefined while loading; null when the story isn't the writer's), isLoading and
 *   loadFailed
 */
export function useStoryStats(request: StoryStatsRequest | null) {
  const { userId } = useSession();
  const query = useQuery({
    queryKey: ['story-stats', userId, request],
    enabled: userId !== null && request !== null,
    queryFn: async () => {
      if (request === null) return null;
      return fetchStoryStats(await requireClient(), request);
    },
    placeholderData: keepPreviousData,
  });
  return { stats: query.data, isLoading: query.isPending, loadFailed: query.isError };
}
