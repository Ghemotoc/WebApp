/**
 * useAbuseImageFileRetry: "Try again" for a suspected abuse image's file that couldn't be deleted
 * (story S1-E10-27; Nora, SAFETY, 23 Dec 2026).
 *
 * Who calls it: AbuseImageFileKept. What it calls: api/abuseImage.ts. Afterwards it reads only the
 * list of files still there again (S1-E10-28): the case already changed when the record was saved.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { AbuseImageFile } from '@/schemas/abuseImage';

import { deleteAbuseImageFile } from '../api/abuseImage';

import { moderationFailureOf } from './useModerationQueue';
import { undeletedFilesKey } from './useUndeletedAbuseFiles';

/**
 * Follows the retry.
 *
 * @param file - the file that is still there
 * @returns retry(), whether it is running, whether the file is gone and why the last try failed
 */
export function useAbuseImageFileRetry(file: AbuseImageFile) {
  const queryClient = useQueryClient();
  const retry = useMutation({
    mutationFn: async () => deleteAbuseImageFile(await requireClient(), file),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: undeletedFilesKey }),
  });
  return {
    retry: () => retry.mutate(),
    isRetrying: retry.isPending,
    isGone: retry.isSuccess,
    failure: moderationFailureOf(retry.isError, retry.error),
  };
}
