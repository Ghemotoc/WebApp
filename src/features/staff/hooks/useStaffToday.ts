/**
 * useStaffToday: the Today page's Needs you list, the last close time and the Claim action
 * (story S1-E11-44).
 *
 * Who calls it: components/today/StaffTodayList.tsx. What it calls: api/staffToday.ts, and
 * claimCase() from the moderation feature (admin_claim_case, S1-E10-03b) for a case's Claim.
 * Read once a minute, and again when staff come back to the tab, like the menu's numbers.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { claimCase } from '@/features/moderation/api/caseClaims';

import { fetchStaffToday, fetchTodayLastClosed, type TodayItem } from '../api/staffToday';

/** What the list needs. */
export interface StaffToday {
  /** The waiting items, or null while loading or after a failure. */
  items: TodayItem[] | null;
  /** True when the list couldn't be read. */
  loadFailed: boolean;
  /** When an item last closed (asked only once the list is empty), or null. */
  lastClosedAt: Date | null;
}

/**
 * Loads the list, and the last close time when the list is empty.
 *
 * @returns the list, whether it failed, and the last close time
 */
export function useStaffToday(): StaffToday {
  // Cached per person, so a second staff account on the same device never sees the first's list.
  const { userId } = useSession();
  const list = useQuery({
    queryKey: ['staff-today', userId],
    enabled: userId !== null,
    staleTime: 60_000,
    refetchInterval: 60_000,
    retry: false,
    queryFn: async () => fetchStaffToday(await requireClient()),
  });
  const isEmpty = list.data !== undefined && list.data.length === 0;
  const lastClosed = useQuery({
    queryKey: ['staff-today-last-closed', userId],
    enabled: userId !== null && isEmpty,
    staleTime: 60_000,
    retry: false,
    queryFn: async () => fetchTodayLastClosed(await requireClient()),
  });
  return {
    items: list.data ?? null,
    loadFailed: list.isError,
    lastClosedAt: lastClosed.data ?? null,
  };
}

/**
 * Claims a case from the list, then refreshes the list and the menu's numbers.
 *
 * @returns TanStack Query's mutation; call mutateAsync with the case ID
 */
export function useClaimTodayCase() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (caseId: string) => claimCase(await requireClient(), caseId),
    onSettled: async () => {
      await queryClient.invalidateQueries({ queryKey: ['staff-today'] });
      await queryClient.invalidateQueries({ queryKey: ['staff-dashboard'] });
    },
  });
}
