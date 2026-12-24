/**
 * useStaffAccountCopy: the data copy of one banned account, for the staff account page (S1-E13-10).
 *
 * Who calls it: AccountPage (whether there is a section) and AccountDataCopy. What it calls:
 * api/staffAccountCopy.ts. Its key starts with 'staff-account', so lifting or applying a sanction on the
 * same page reads it again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  fetchStaffAccountCopy,
  sendAccountCopyLink,
  StaffCopyError,
  type StaffCopyFailure,
} from '../api/staffAccountCopy';

/**
 * The reason a call failed, or null when it didn't.
 *
 * @returns the reason; unreachable for anything that isn't a StaffCopyError
 */
function failureOf(error: unknown): StaffCopyFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof StaffCopyError ? error.failure : 'unreachable';
}

/**
 * Follows one account's data copy.
 *
 * @param userId - the account
 * @param isEnabled - false for a role that can't see it, so nothing is asked
 * @returns the copy (null when the account has none), loadFailed, send(note) and its state
 */
export function useStaffAccountCopy(userId: string, isEnabled = true) {
  const queryClient = useQueryClient();
  const queryKey = ['staff-account', userId, 'data-copy'];
  const copy = useQuery({
    queryKey,
    enabled: isEnabled,
    retry: false,
    queryFn: async () => fetchStaffAccountCopy(await requireClient(), userId),
  });
  const sending = useMutation({
    mutationFn: async (note: string) => sendAccountCopyLink(await requireClient(), userId, note),
    onSettled: () => queryClient.invalidateQueries({ queryKey }),
  });
  return {
    copy: copy.data ?? null,
    loadFailed: copy.isError,
    send: (note: string) => sending.mutateAsync(note),
    isSending: sending.isPending,
    hasSent: sending.isSuccess,
    sendFailure: failureOf(sending.error),
  };
}
