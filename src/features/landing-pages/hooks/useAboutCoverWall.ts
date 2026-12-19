/**
 * useAboutCoverWall: the covers on the About us hero's wall, shuffled again on every visit
 * (ABOUT-3, board v5.8).
 *
 * Who calls it: components/about/CoverWallHero.tsx. What it calls: fetchAboutCoverWall().
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchAboutCoverWall } from '../api/aboutCoverWall';

/**
 * Reads the covers once per visit: kept while the page is open, read again on the next visit.
 *
 * @param isOn - false skips the read (the editor's preview draws empty places instead)
 * @returns the query: data is the stories, shuffled
 */
export function useAboutCoverWall(isOn: boolean) {
  return useQuery({
    queryKey: ['about-cover-wall'],
    enabled: isOn,
    // One shuffle a visit: never read again while the page stays open, dropped once it closes.
    staleTime: Number.POSITIVE_INFINITY,
    gcTime: 0,
    retry: 1,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchAboutCoverWall(client);
    },
  });
}
