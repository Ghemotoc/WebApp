/**
 * useQueueClaim: claiming a case straight from the Report queue with the C key, then "Claimed.
 * Undo" for 8 seconds (story S1-E11-46; design books item 14, "Undo").
 *
 * Who calls it: ModerationQueuePage, through useQueueKeys's onClaim. What it calls:
 * api/caseClaims.ts claimCase() and, for Undo, releaseCase() (admin_claim_case() and
 * admin_release_case(), which check the role and write the audit log, S1-E10-03b), and the
 * shared Undo note. After a claim or an undo every 'moderation' query is read again, so the
 * queue shows who has the case.
 */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useUndo } from '@/lib/undo/useUndo';

import { claimCase, releaseCase } from '../api/caseClaims';
import type { QueueCase } from '../api/moderationQueue';

import { moderationFailureOf } from './useModerationQueue';

/** The id of the Report queue's list of cases, which the queue keys move through. */
export const queueCaseListId = 'queue-cases';

/**
 * Follows claims made from the queue.
 *
 * @param cases - the cases on screen, to skip one already claimed by the caller
 * @returns claim(caseId) and the last claim's failure (refused, not_allowed or unreachable)
 */
export function useQueueClaim(cases: QueueCase[]) {
  const { t } = useTranslation('moderation');
  const queryClient = useQueryClient();
  const { offerUndo } = useUndo();
  const refresh = () => queryClient.invalidateQueries({ queryKey: ['moderation'] });

  // Step 1: claim, then offer Undo, which lets go of the claim again.
  const claim = useMutation({
    mutationFn: async (caseId: string) => claimCase(await requireClient(), caseId),
    onSuccess: (_nothing, caseId) =>
      offerUndo({
        message: t('claims.claimedNote'),
        undo: async () => {
          await releaseCase(await requireClient(), caseId);
          await refresh();
        },
      }),
    onSettled: refresh,
  });

  return {
    // Step 2: a case the caller already holds needs no second claim.
    claim: (caseId: string) => {
      const theCase = cases.find((candidate) => candidate.id === caseId);
      if (theCase === undefined || theCase.claimedByMe) return;
      claim.mutate(caseId);
    },
    failure: moderationFailureOf(claim.isError, claim.error),
  };
}

/**
 * The next case nobody has claimed, by deadline: the one N jumps to.
 *
 * @param cases - the cases on screen
 * @returns its ID, or null when every open case is claimed or decided
 */
export function nextUnclaimedCaseId(cases: QueueCase[]): string | null {
  const waiting = cases.filter(
    (theCase) => theCase.claimedByHandle === null && theCase.decision === null,
  );
  // ISO times sort as text, earliest first.
  const sorted = [...waiting].sort((first, second) =>
    first.deadlineAt.localeCompare(second.deadlineAt),
  );
  return sorted[0]?.id ?? null;
}
