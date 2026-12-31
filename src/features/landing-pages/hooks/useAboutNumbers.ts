/**
 * useAboutNumbers: the live numbers at the end of the About us page (S1-E5-15).
 *
 * Who calls it: components/about/AboutNumbers.tsx. What it calls: fetchAboutNumbers(). On a first
 * visit the answer is already in the page's HTML (server/start-data.ts).
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchAboutNumbers, type AboutNumbers } from '../api/aboutNumbers';

/** The database counts again every 10 minutes, so asking sooner brings nothing new. */
const freshForMilliseconds = 10 * 60 * 1000;

/**
 * Reads the numbers.
 *
 * @returns the numbers; null while they load, when there is nothing to show and when they can't be
 *   read (the section is then left out, never a 0 or an error)
 */
export function useAboutNumbers(): AboutNumbers | null {
  const query = useQuery({
    queryKey: ['about-page-numbers'],
    staleTime: freshForMilliseconds,
    retry: 1,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchAboutNumbers(client);
    },
  });
  return query.data ?? null;
}
