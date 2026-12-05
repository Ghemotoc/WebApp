/**
 * useMyClassContests: the competitions running in the signed-in member's classes, for the hub's
 * Contests and the Contests and results page (NEWLOOK-3c, board A03: "Class contest · only the
 * class sees it").
 *
 * Who calls it: HubContests and ContestsPage. What it calls: api/contestsAndResults.ts, and
 * useSession so a visitor who isn't signed in never asks the database.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchMyClassContests, type ClassContest } from '../api/contestsAndResults';

/**
 * Follows the caller's class competitions.
 *
 * @returns classContests (empty while loading, signed out or without a class) and loadFailed
 */
export function useMyClassContests(): { classContests: ClassContest[]; loadFailed: boolean } {
  const { userId } = useSession();
  // One cache entry per person: the list depends on their classes.
  const query = useQuery<ClassContest[]>({
    queryKey: ['my-class-contests', userId],
    enabled: userId !== null,
    queryFn: async () => fetchMyClassContests(await requireClient()),
  });
  return { classContests: query.data ?? [], loadFailed: query.isError };
}
