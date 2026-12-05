/**
 * useWritingDays: the signed-in member's writing days, writing month, streak and milestones, and
 * the changes Settings and staff make to them (NEWLOOK-3c; boards A01, A03 and J34).
 *
 * Who calls it: HubWritingDays and HubMilestones on the Writers' hub, HomeWritingWeek on Home,
 * WritingDaysSettings in Settings › Reading, and StaffWritingDaysSection on Staff › Hub.
 * What it calls: api/writingDays.ts, and useSession so a visitor who isn't signed in never asks
 * the database.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import {
  fetchWritingDays,
  saveWritingHabit,
  setWritingFeatureShown,
  type WritingDays,
  type WritingFeature,
  type WritingHabitChange,
} from '../api/writingDays';

/** The query's first key; every change below refreshes it. */
export const writingDaysQueryKey = 'writing-days';

/**
 * Follows the member's writing days.
 *
 * @returns days (null while loading, signed out or after a failure) and loadFailed
 */
export function useWritingDays(): { days: WritingDays | null; loadFailed: boolean } {
  const { userId } = useSession();
  // One cache entry per person: the numbers are about the caller only.
  const query = useQuery<WritingDays>({
    queryKey: [writingDaysQueryKey, userId],
    enabled: userId !== null,
    queryFn: async () => fetchWritingDays(await requireClient()),
  });
  return { days: query.data ?? null, loadFailed: query.isError };
}

/**
 * Saves the member's weekly target, month goal and streak choice, then reads the days again.
 *
 * @returns the mutation
 */
export function useSaveWritingHabit() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (change: WritingHabitChange) =>
      saveWritingHabit(await requireClient(), change),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: [writingDaysQueryKey] }),
  });
}

/**
 * Staff: switches the writing days, the milestones or the reading goal on or off for everyone.
 *
 * @returns the mutation; each change refreshes the flags and the member's own view
 */
export function useSetWritingFeatureShown() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (change: { feature: WritingFeature; turnOn: boolean }) =>
      setWritingFeatureShown(await requireClient(), change.feature, change.turnOn),
    onSuccess: async () => {
      await queryClient.invalidateQueries({ queryKey: [writingDaysQueryKey] });
      // The reading goal's key (useReadingGoal), named here so the hub doesn't import the Library.
      await queryClient.invalidateQueries({ queryKey: ['reading-goal'] });
      await queryClient.invalidateQueries({ queryKey: ['feature-flags'] });
    },
  });
}
