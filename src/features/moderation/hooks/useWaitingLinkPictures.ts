/**
 * useWaitingLinkPictures: how many link picture files wait too long to be deleted (S1-E10-45).
 *
 * Who calls it: WaitingLinkPictures (Today). What it calls: api/waitingLinkPictures.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchWaitingLinkPictures } from '../api/waitingLinkPictures';

import { moderationFailureOf } from './useModerationQueue';

/**
 * Reads the number afresh each time the page opens.
 *
 * @returns the number, and why a read failed ('not_allowed' for staff without the permission)
 */
export function useWaitingLinkPictures() {
  const waiting = useQuery({
    queryKey: ['moderation', 'waiting-link-pictures'],
    staleTime: 0,
    retry: false,
    queryFn: async () => fetchWaitingLinkPictures(await requireClient()),
  });
  return {
    count: waiting.data ?? 0,
    failure: moderationFailureOf(waiting.isError, waiting.error),
  };
}
