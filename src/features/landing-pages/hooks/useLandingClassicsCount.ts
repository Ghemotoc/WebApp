/**
 * useLandingClassicsCount: how many classics a visitor can open, for {{classicsCount}} in the
 * home page's copy ("4,475 classics, free and complete."; LANDING-FIX-1a).
 *
 * Who calls it: LandingStay on the home page and the Classics page's ClassicsHero. Landing pages read the count with the page itself
 * (fetchPublicLandingPage), so they need no hook.
 * What it calls: fetchLandingClassicsCount() in api/landingPages.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchLandingClassicsCount } from '../api/landingPages';

/** The count changes only when staff publish a classic, so an hour is fresh enough. */
const freshForMilliseconds = 60 * 60 * 1000;

/**
 * Reads the count once an hour at most.
 *
 * @returns the count, or null while loading, when there is none or when it can't be read (the
 *   copy then says "thousands of", so the page reads the same without it)
 */
export function useLandingClassicsCount(): number | null {
  const query = useQuery({
    queryKey: ['landing-classics-count'],
    staleTime: freshForMilliseconds,
    retry: false,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchLandingClassicsCount(client);
    },
  });
  return query.data ?? null;
}
