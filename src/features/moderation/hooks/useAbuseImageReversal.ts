/**
 * useAbuseImageReversal: reversing the decision about a suspected sexual image of a child on its case
 * (story S1-E10-29; Laura, LEGAL, and Nora, SAFETY, 23 Dec 2026).
 *
 * Who calls it: AbuseImageReversal (case page). What it calls: api/abuseImageReversal.ts.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { changeReversal, fetchReversal, type ReversalChange } from '../api/abuseImageReversal';

import { moderationFailureOf } from './useModerationQueue';

/**
 * Follows the reversal of one case.
 *
 * @param caseId - the case
 * @returns the reversal (null when the case never had a record), change() and their states
 */
export function useAbuseImageReversal(caseId: string) {
  const queryClient = useQueryClient();
  const reversal = useQuery({
    queryKey: ['moderation', 'abuse-image-reversal', caseId],
    // Another person may have asked or confirmed since, so the page never shows an old answer.
    staleTime: 0,
    retry: false,
    queryFn: async () => fetchReversal(await requireClient(), caseId),
  });
  // A reversal changes the picture, the ban, the appeal and the record, and a refusal often means that
  // someone else was faster. So the whole case is read again either way.
  const change = useMutation({
    mutationFn: async (wanted: ReversalChange) =>
      changeReversal(await requireClient(), caseId, wanted),
    onSettled: () => queryClient.invalidateQueries({ queryKey: ['moderation'] }),
  });
  return {
    reversal: reversal.data ?? null,
    failure: moderationFailureOf(reversal.isError, reversal.error),
    change: (wanted: ReversalChange) => change.mutateAsync(wanted),
    isChanging: change.isPending,
    changeFailure: moderationFailureOf(change.isError, change.error),
  };
}
