/**
 * useAbuseImageStep: "Sexual image of a minor" on the case page (story S1-E10-18, REPORT-1).
 *
 * Who calls it: CasePage, which keeps it above the case itself: once the record is saved the case
 * moves to safeguarding, so it leaves the page of a moderator without that permission, and the
 * "done" message must stay. What it calls: api/abuseImage.ts.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import type { AbuseImageRequest } from '@/schemas/abuseImage';

import { rejectAbuseImage } from '../api/abuseImage';

import { moderationFailureOf } from './useModerationQueue';

/**
 * Follows the step.
 *
 * @returns reject(), whether it is running, what it did once done (outcome, else null) and why it
 *   last failed
 */
export function useAbuseImageStep() {
  const queryClient = useQueryClient();
  const step = useMutation({
    mutationFn: async (request: AbuseImageRequest) =>
      rejectAbuseImage(await requireClient(), request),
    // Every key starts with 'moderation': the case, its evidence and the queue all change.
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['moderation'] }),
  });
  return {
    reject: (request: AbuseImageRequest) => step.mutate(request),
    isSaving: step.isPending,
    outcome: step.data ?? null,
    failure: moderationFailureOf(step.isError, step.error),
  };
}
