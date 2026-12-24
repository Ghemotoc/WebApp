/**
 * useOpenReversals: the reversed decisions that wait for a second person or for the police to be told
 * (story S1-E10-29; no email to staff, Robert, 22 Dec 2026, so Today says it).
 *
 * Who calls it: OpenReversals (Today). What it calls: api/abuseImageReversal.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchOpenReversals } from '../api/abuseImageReversal';

import { moderationFailureOf } from './useModerationQueue';

/**
 * Follows the list.
 *
 * @returns the reversals that wait, and why a read failed ('not_allowed' for staff without the permission)
 */
export function useOpenReversals() {
  const reversals = useQuery({
    queryKey: ['moderation', 'open-reversals'],
    staleTime: 0,
    retry: false,
    queryFn: async () => fetchOpenReversals(await requireClient()),
  });
  return {
    reversals: reversals.data ?? [],
    failure: moderationFailureOf(reversals.isError, reversals.error),
  };
}
