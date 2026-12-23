/**
 * useBanAppeal: appeals against one account's ban that came by email, for the staff account page
 * (S1-E10-30).
 *
 * Who calls it: AccountPage (whether there is a section) and BanAppealPanel. What it calls:
 * api/banAppeal.ts. Its key starts with 'staff-account', so lifting the ban on the same page reads it
 * again; recording one also reads the appeals queue again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  BanAppealError,
  fetchBanAppeal,
  recordAppeal,
  type BanAppealFailure,
  type EmailedAppeal,
} from '../api/banAppeal';

/**
 * The reason a call failed, or null when it didn't.
 *
 * @returns the reason; unreachable for anything that isn't a BanAppealError
 */
function failureOf(error: unknown): BanAppealFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof BanAppealError ? error.failure : 'unreachable';
}

/**
 * Follows one account's appeal.
 *
 * @param userId - the account
 * @param isEnabled - false for an account that isn't banned, so nothing is asked
 * @returns the state (null when there is none), why it couldn't load, record() and its state
 */
export function useBanAppeal(userId: string, isEnabled: boolean) {
  const queryClient = useQueryClient();
  const queryKey = ['staff-account', userId, 'ban-appeal'];
  const state = useQuery({
    queryKey,
    enabled: isEnabled,
    retry: false,
    queryFn: async () => fetchBanAppeal(await requireClient(), userId),
  });
  const recording = useMutation({
    mutationFn: async (appeal: EmailedAppeal) =>
      recordAppeal(await requireClient(), userId, appeal),
    onSettled: async () => {
      await queryClient.invalidateQueries({ queryKey });
      await queryClient.invalidateQueries({ queryKey: ['moderation', 'appeals'] });
    },
  });
  return {
    banAppeal: state.data ?? null,
    loadFailure: failureOf(state.error),
    record: (appeal: EmailedAppeal) => recording.mutateAsync(appeal),
    isRecording: recording.isPending,
    recordedReference: recording.data ?? null,
    recordFailure: failureOf(recording.error),
  };
}
