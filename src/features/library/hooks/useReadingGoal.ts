/**
 * useReadingGoal: the signed-in member's private reading goal and the change the goal form makes
 * (NEWLOOK reading goal; boards A01, C01 and C08).
 *
 * Who calls it: HomeWritingWeek (Home's This week card), ReadingGoalBox and ReadingGoalForm in the
 * Library. What it calls: api/readingGoal.ts, and useSession so a visitor who isn't signed in
 * never asks the database.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchReadingGoal,
  saveReadingGoal,
  type ReadingGoal,
  type ReadingGoalChoice,
} from '../api/readingGoal';

/** The query's first key; a saved goal and the staff switch refresh it. */
export const readingGoalQueryKey = 'reading-goal';

/**
 * Follows the member's reading goal.
 *
 * @returns goal (null while loading, signed out or after a failure) and loadFailed
 */
export function useReadingGoal(): { readingGoal: ReadingGoal | null; loadFailed: boolean } {
  const { userId } = useSession();
  // One cache entry per person: the goal and the count are about the caller only.
  const query = useQuery<ReadingGoal>({
    queryKey: [readingGoalQueryKey, userId],
    enabled: userId !== null,
    queryFn: async () => fetchReadingGoal(await requireClient()),
  });
  return { readingGoal: query.data ?? null, loadFailed: query.isError };
}

/**
 * Sets, changes or (with null) removes the goal, then reads it again.
 *
 * @returns the mutation
 */
export function useSaveReadingGoal() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (choice: ReadingGoalChoice | null) =>
      saveReadingGoal(await requireClient(), choice),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: [readingGoalQueryKey] }),
  });
}
