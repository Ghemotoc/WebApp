/**
 * useMemberDetails: the account page's "Member details" panel (bundle ADMIN-EDIT): reads a
 * member's username, pen name, bio, avatar, country and language, and changes one with a reason.
 *
 * Who calls it: MemberDetails. What it calls: api/memberDetails.ts. After a change the panel and
 * the rest of the account page are read again (every account key starts with 'staff-account'), so
 * the heading shows a new username or pen name at once.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import {
  askBirthDateProof,
  changeMemberDetail,
  fetchMemberDetails,
  MemberDetailError,
  type MemberDetailChange,
  type MemberDetailFailure,
} from '../api/memberDetails';

import { requireStaffClient } from './requireStaffClient';

/**
 * A thrown error as a reason the panel can explain.
 *
 * @param error - what the query or the change threw
 * @returns the reason, or null when nothing failed
 */
function detailFailureOf(error: unknown): MemberDetailFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof MemberDetailError ? error.failure : 'unreachable';
}

/**
 * Follows one member's details.
 *
 * @param userId - the account
 * @returns details (null while loading), readFailure, change(), changeFailure, doneDetail (the
 *   last detail changed) and isBusy; askProof(reason) with askFailure, hasAskedProof and isAsking
 */
export function useMemberDetails(userId: string) {
  const queryClient = useQueryClient();
  // Step 1: the details, under the account page's key family.
  const details = useQuery({
    queryKey: ['staff-account', userId, 'details'],
    queryFn: async () => fetchMemberDetails(await requireStaffClient(), userId),
    enabled: userId !== '',
  });
  // Step 2: a change, then the whole account page read again.
  const change = useMutation({
    mutationFn: async (wanted: MemberDetailChange) =>
      changeMemberDetail(await requireStaffClient(), userId, wanted),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['staff-account', userId] }),
  });
  // Step 3: the document staff ask for before an earlier date of birth (S1-E2-28).
  const askProof = useMutation({
    mutationFn: async (reason: string) =>
      askBirthDateProof(await requireStaffClient(), userId, reason),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['staff-account', userId] }),
  });
  return {
    details: details.data ?? null,
    readFailure: detailFailureOf(details.error),
    change: (wanted: MemberDetailChange) => change.mutateAsync(wanted),
    changeFailure: detailFailureOf(change.error),
    resetChange: change.reset,
    doneDetail: change.isSuccess ? change.variables.detail : null,
    isBusy: change.isPending,
    askProof: (reason: string) => askProof.mutateAsync(reason),
    askFailure: detailFailureOf(askProof.error),
    hasAskedProof: askProof.isSuccess,
    isAsking: askProof.isPending,
  };
}
