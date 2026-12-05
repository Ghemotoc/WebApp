/**
 * useContestResults: the contests whose results are published, for the Contests and results page
 * (NEWLOOK-3c, board A03). Anyone may read them, signed in or not, as on each contest's landing
 * page.
 *
 * Who calls it: ContestsPage. What it calls: api/contestsAndResults.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchContestsWithResults, type ContestWithResults } from '../api/contestsAndResults';

/**
 * Follows the published results.
 *
 * @returns results (empty while loading), isLoaded and loadFailed
 */
export function useContestResults(): {
  results: ContestWithResults[];
  isLoaded: boolean;
  loadFailed: boolean;
} {
  // One entry for everyone: the list is the same for every reader.
  const query = useQuery<ContestWithResults[]>({
    queryKey: ['contest-results'],
    queryFn: async () => fetchContestsWithResults(await requireClient()),
  });
  return { results: query.data ?? [], isLoaded: query.isSuccess, loadFailed: query.isError };
}
