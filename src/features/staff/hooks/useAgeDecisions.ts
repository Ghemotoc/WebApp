/**
 * useAgeDecisions and useAgeClosing: the accounts whose date of birth is in doubt, and the reasons one of
 * them can be closed for (story S1-E2-32).
 *
 * Who calls them: AgeDecisionsWaiting and CloseForAge. What they call: api/ageDecisions.ts. The second
 * one's key starts with the account page's, so every action there reads it again.
 */
import { useQuery } from '@tanstack/react-query';

import { fetchAgeClosing, fetchAgeDecisions } from '../api/ageDecisions';

import { requireStaffClient } from './requireStaffClient';

/**
 * Reads the list each time its page opens, so an account that was just closed is gone.
 *
 * @returns the accounts (empty while loading), isLoading and loadFailed
 */
export function useAgeDecisions() {
  const waiting = useQuery({
    queryKey: ['staff-age-decisions'],
    retry: false,
    refetchOnMount: 'always',
    queryFn: async () => fetchAgeDecisions(await requireStaffClient()),
  });
  return {
    accounts: waiting.data ?? [],
    isLoading: waiting.isLoading,
    loadFailed: waiting.isError,
  };
}

/**
 * Reads the reasons one account can be closed for.
 *
 * @param userId - the account
 * @param isOffered - false for an account that can't be closed, so nothing is asked
 * @returns the choices (null while loading or not in use) and loadFailed
 */
export function useAgeClosing(userId: string, isOffered: boolean) {
  const closing = useQuery({
    queryKey: ['staff-account', userId, 'age-closing'],
    retry: false,
    enabled: isOffered,
    queryFn: async () => fetchAgeClosing(await requireStaffClient(), userId),
  });
  return { choices: closing.data ?? null, loadFailed: closing.isError };
}
