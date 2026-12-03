/**
 * useStaffDashboard and useStaffMenuCounts: the admin site's numbers at a glance (bundle DASH-1)
 * and the side menu's group numbers (S1-E11-41).
 *
 * Who calls it: components/StaffDashboardTiles.tsx (the tiles) and components/StaffSideMenu.tsx
 * (the group numbers). What it calls: api/staffDashboard.ts and api/staffMenuCounts.ts. Both hooks
 * share one cached read of staff_dashboard(), so the menu on every staff page costs no extra call.
 * The numbers are counted live; one read a minute (and again when staff come back to the tab)
 * keeps them fresh enough without asking the database on every page.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import type { Json } from '@/lib/database.types';

import {
  dashboardTilesFromAnswer,
  fetchStaffDashboard,
  type DashboardTile,
} from '../api/staffDashboard';
import { menuCountsFromAnswer, type StaffMenuCounts } from '../api/staffMenuCounts';

/**
 * The one shared read, shaped by `select` for each caller.
 *
 * @param select - turns the database's answer into what the caller shows
 * @returns TanStack Query's result with the shaped data
 */
function useDashboardAnswer<Shaped>(select: (answer: Json) => Shaped) {
  // Cached per person, so a second staff account on the same device never sees the first's numbers.
  const { userId } = useSession();
  return useQuery<Json, Error, Shaped>({
    queryKey: ['staff-dashboard', userId],
    enabled: userId !== null,
    staleTime: 60_000,
    retry: false,
    queryFn: async () => fetchStaffDashboard(await requireClient()),
    select,
  });
}

/**
 * Loads the home page's numbers.
 *
 * @returns the tiles (null while loading or after a failure) and whether the read failed
 */
export function useStaffDashboard(): { tiles: DashboardTile[] | null; loadFailed: boolean } {
  const query = useDashboardAnswer(dashboardTilesFromAnswer);
  return { tiles: query.data ?? null, loadFailed: query.isError };
}

/**
 * Loads the side menu's group numbers (S1-E11-41).
 *
 * @returns the numbers by group; empty while loading or after a failure, so the menu simply
 *   shows no numbers instead of an error (the home page reports a failed read)
 */
export function useStaffMenuCounts(): StaffMenuCounts {
  const query = useDashboardAnswer(menuCountsFromAnswer);
  return query.data ?? {};
}
