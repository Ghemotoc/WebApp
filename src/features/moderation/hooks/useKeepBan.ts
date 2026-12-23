/**
 * useKeepBan: staff keep the ban of a person who was under 18 and asked to end it early (S1-E13-12).
 *
 * Who calls it: EarlyBanEnd. What it calls: api/sanctions.ts keepBan(). Nothing on the page changes, so
 * nothing is read again.
 */
import { useMutation } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { keepBan } from '../api/sanctions';

import { moderationFailureOf } from './useModerationQueue';

/**
 * Follows the decision to keep one ban.
 *
 * @param sanctionId - the ban
 * @returns keep(reason), whether it is saved, its failure and isBusy
 */
export function useKeepBan(sanctionId: string) {
  const keeping = useMutation({
    mutationFn: async (reason: string) => keepBan(await requireClient(), sanctionId, reason),
  });
  return {
    keep: (reason: string) => keeping.mutateAsync(reason),
    isKept: keeping.isSuccess,
    failure: moderationFailureOf(keeping.isError, keeping.error),
    isBusy: keeping.isPending,
  };
}
