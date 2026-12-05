/**
 * useLandingWritersThisMonth: how many writers wrote this month, for the line under a landing
 * page hero's live count (NEWLOOK-3d, board A10: "3,412 writers · updated every minute").
 *
 * Who calls it: LandingHero's writers line, only when the hero's live count is on.
 * What it calls: fetchLandingWritersThisMonth() in api/landingPages.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchLandingWritersThisMonth } from '../api/landingPages';

/** How often the count is read again: once a minute, like the words total (story 1.10). */
const refreshMilliseconds = 60 * 1000;

/**
 * Reads the count, and reads it again every minute while the page is open.
 *
 * @param isOn - false skips the read (the hero has no live count, or it is the editor's preview)
 * @returns the query: data is the count, or null under five writers
 */
export function useLandingWritersThisMonth(isOn: boolean) {
  return useQuery({
    queryKey: ['landing-writers-this-month'],
    enabled: isOn,
    staleTime: refreshMilliseconds,
    refetchInterval: refreshMilliseconds,
    retry: 1,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchLandingWritersThisMonth(client);
    },
  });
}
