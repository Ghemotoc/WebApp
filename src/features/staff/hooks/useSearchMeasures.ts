/**
 * useSearchMeasures: the staff Metrics page's search weeks (SEARCH-2e).
 *
 * Who calls it: components/metrics/SearchNumbersTable.tsx. What it calls: api/searchMeasures.ts.
 * Daily totals change slowly, so one read every five minutes is enough.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';

import { fetchSearchMeasures, type SearchWeek } from '../api/searchMeasures';

/**
 * Loads the weeks.
 *
 * @returns the weeks (null while loading or after a failure) and whether loading failed
 */
export function useSearchMeasures(): { weeks: SearchWeek[] | null; failed: boolean } {
  const query = useQuery<SearchWeek[]>({
    queryKey: ['metrics-search'],
    staleTime: 5 * 60 * 1000,
    retry: false,
    queryFn: async () => fetchSearchMeasures(await requireClient()),
  });
  return { weeks: query.data ?? null, failed: query.isError };
}
