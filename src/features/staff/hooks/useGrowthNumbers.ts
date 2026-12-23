/**
 * useGrowthNumbers: the growth graphs' numbers for a time range (bundle GROWTH-STATS-1).
 *
 * Who calls it: components/metrics/GrowthSection.tsx and CountryLists.tsx (which share one read
 * for the opening range). What it calls: api/growthNumbers.ts.
 */
import { keepPreviousData, useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchGrowthNumbers, type GrowthNumbers, type GrowthRange } from '../api/growthNumbers';
import { MarchNumbersError } from '../api/marchNumbers';

/**
 * Loads the numbers. While another range loads, the last one stays on the page.
 *
 * @param range - the range in days, or null for everything
 * @returns the numbers (null before the first answer or after a failure) and whether it failed
 */
export function useGrowthNumbers(range: GrowthRange): {
  numbers: GrowthNumbers | null;
  hasFailed: boolean;
} {
  const query = useQuery<GrowthNumbers>({
    queryKey: ['growth-numbers', range],
    staleTime: 5 * 60 * 1000,
    retry: false,
    placeholderData: keepPreviousData,
    queryFn: async () => {
      // No database settings means nothing can be read.
      const client = await getSupabaseClient();
      if (client === null) throw new MarchNumbersError('unreachable');
      return fetchGrowthNumbers(client, range);
    },
  });
  return { numbers: query.data ?? null, hasFailed: query.isError };
}
