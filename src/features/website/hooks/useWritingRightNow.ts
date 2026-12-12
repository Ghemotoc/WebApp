/**
 * useWritingRightNow: who is writing right now, for the faces strip under the landing's hero
 * (HERO-2; board A02).
 *
 * Who calls it: LandingFacts. What it calls: fetchWritingRightNow() in api/writingRightNow.ts.
 * It reads again every minute while the page is open, like the landing pages' live counts.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchWritingRightNow, type WritingRightNow } from '../api/writingRightNow';

/** How often the strip is read again: once a minute. */
const refreshMilliseconds = 60 * 1000;

/**
 * Reads who is writing right now, and reads it again every minute.
 *
 * @returns the query: data is the total and the faces
 */
export function useWritingRightNow() {
  return useQuery<WritingRightNow>({
    queryKey: ['writing-right-now'],
    staleTime: refreshMilliseconds,
    refetchInterval: refreshMilliseconds,
    retry: 1,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchWritingRightNow(client);
    },
  });
}
