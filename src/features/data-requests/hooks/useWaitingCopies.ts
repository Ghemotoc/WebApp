/**
 * useWaitingCopies: the data copies of banned people that wait for a staff check (S1-E13-13).
 *
 * Who calls it: WaitingCopies. What it calls: api/waitingCopies.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchWaitingCopies } from '../api/waitingCopies';

import { dataRequestsKey } from './useStaffDataRequests';

/**
 * Reads the list each time a page that shows it opens, so a copy that was just sent is gone.
 *
 * @returns the copies (empty while loading) and loadFailed
 */
export function useWaitingCopies() {
  const copies = useQuery({
    queryKey: [dataRequestsKey, 'waiting-copies'],
    retry: false,
    refetchOnMount: 'always',
    queryFn: async () => fetchWaitingCopies(await requireClient()),
  });
  return { copies: copies.data ?? [], loadFailed: copies.isError };
}
