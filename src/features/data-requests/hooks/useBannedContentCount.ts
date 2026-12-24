/**
 * useBannedContentCount: how many banned accounts the twelve-month deletion is about (S1-E13-12).
 *
 * Who calls it: BannedContentCount. What it calls: api/bannedContentCount.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchBannedContentCount } from '../api/bannedContentCount';

import { dataRequestsKey } from './useStaffDataRequests';

/**
 * Reads the count once for the page.
 *
 * @returns the count (null when there is nothing to show) and loadFailed
 */
export function useBannedContentCount() {
  const count = useQuery({
    queryKey: [dataRequestsKey, 'banned-content-count'],
    retry: false,
    queryFn: async () => fetchBannedContentCount(await requireClient()),
  });
  return { count: count.data ?? null, loadFailed: count.isError };
}
