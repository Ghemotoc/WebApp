/**
 * useUndeletedAbuseFiles: the suspected abuse images whose file is not deleted yet, and "Try again"
 * for each (story S1-E10-28; Nora, SAFETY, 23 Dec 2026).
 *
 * Who calls it: UndeletedAbuseFiles (Today and the case page). What it calls: api/abuseImage.ts.
 * Staff without the picture review permission are refused by the database, so their list is empty.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { deleteWaitingAbuseFile, fetchUndeletedAbuseFiles } from '../api/abuseImage';

import { moderationFailureOf } from './useModerationQueue';

/** Every list of undeleted files; it starts with "moderation", so the step itself reads it again. */
export const undeletedFilesKey = ['moderation', 'undeleted-abuse-files'];

/**
 * Follows the list.
 *
 * @param caseId - one case, or null for every one
 * @returns the files, retry(), which record is being retried, which one failed and why, and whether
 *   the last try deleted a file
 */
export function useUndeletedAbuseFiles(caseId: string | null) {
  const queryClient = useQueryClient();
  // Step 1: what is still there, read afresh each time the page opens.
  const files = useQuery({
    queryKey: [...undeletedFilesKey, caseId],
    staleTime: 0,
    retry: false,
    queryFn: async () => fetchUndeletedAbuseFiles(await requireClient(), caseId),
  });
  // Step 2: after each try the list is read again, so a deleted file leaves it.
  const retry = useMutation({
    mutationFn: async (evidenceId: string) =>
      deleteWaitingAbuseFile(await requireClient(), evidenceId),
    onSettled: () => queryClient.invalidateQueries({ queryKey: undeletedFilesKey }),
  });
  return {
    files: files.data ?? [],
    retry: (evidenceId: string) => retry.mutate(evidenceId),
    retryingId: retry.isPending ? retry.variables : null,
    failedId: retry.isError ? retry.variables : null,
    failure: moderationFailureOf(retry.isError, retry.error),
    hasDeleted: retry.isSuccess,
  };
}
