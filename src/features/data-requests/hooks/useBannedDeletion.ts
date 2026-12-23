/**
 * useBannedDeletion: the deletion a banned person asked for, for the data request's page (S1-E13-11).
 *
 * Who calls it: StaffDataRequestPage. What it calls: api/bannedDeletion.ts. Its key starts with
 * dataRequestsKey, so every action on the request reads it again.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import {
  BannedDeletionError,
  changeBannedDeletion,
  fetchBannedDeletion,
  type BannedDeletionChange,
  type BannedDeletionFailure,
} from '../api/bannedDeletion';

import { dataRequestsKey } from './useStaffDataRequests';

/**
 * The reason a call failed, or null when it didn't.
 *
 * @returns the reason; unreachable for anything that isn't a BannedDeletionError
 */
function failureOf(error: unknown): BannedDeletionFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof BannedDeletionError ? error.failure : 'unreachable';
}

/**
 * Follows one request's deletion.
 *
 * @param requestId - the data request
 * @param isEnabled - false for a request that isn't about deletion, so nothing is asked
 * @returns the deletion (null when the account isn't banned), loadFailed, change(change, note) and its
 * state
 */
export function useBannedDeletion(requestId: string, isEnabled: boolean) {
  const queryClient = useQueryClient();
  const deletion = useQuery({
    queryKey: [dataRequestsKey, 'banned-deletion', requestId],
    enabled: isEnabled,
    retry: false,
    queryFn: async () => fetchBannedDeletion(await requireClient(), requestId),
  });
  const changing = useMutation({
    mutationFn: async (wanted: { change: BannedDeletionChange; note: string }) =>
      changeBannedDeletion(await requireClient(), requestId, wanted.change, wanted.note),
    onSettled: () => queryClient.invalidateQueries({ queryKey: [dataRequestsKey] }),
  });
  return {
    deletion: deletion.data ?? null,
    isLoading: isEnabled && deletion.isPending,
    loadFailed: deletion.isError,
    change: (change: BannedDeletionChange, note: string) => changing.mutateAsync({ change, note }),
    isChanging: changing.isPending,
    changeFailure: failureOf(changing.error),
  };
}
