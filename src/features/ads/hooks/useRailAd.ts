/**
 * useRailAd: the ad for the wide reader's two advert rails (bundle WIDE-2; board B18-ReaderWide).
 *
 * As with every other ad, visitors see the rails too, reading a free classic for example (ADS;
 * Robert, 2 Dec 2026, replacing G7e's "no ads for visitors"). The answer is kept for five
 * minutes per context and account, like a page's slots.
 * Who calls it: RailAd, which the reader fetches only on a window with room for rails and no
 * side column, so phones and the side column's readers never run it. What it calls next:
 * useSession() and fetchRailAd() in api/railAds.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { getSupabaseClient } from '@/lib/supabase';
import type { AdPageContext, SlotAd } from '@/schemas/ads';

import { adContextFor } from '../api/ads';
import { fetchRailAd } from '../api/railAds';

/** Ads change at most once a day; five minutes keeps the rails steady while reading. */
const railFreshMilliseconds = 5 * 60 * 1000;

/**
 * Reads the rails' ad once per context and account, for visitors and members alike. Both rails
 * share the one answer (the same query key).
 *
 * @param context - the chapter's story and language
 * @returns the network's ad, or null while loading, on an error, or when no rail may show
 */
export function useRailAd(context: AdPageContext): SlotAd | null {
  const session = useSession();
  // Step 1: ask once we know who reads; visitors get the rails too (ADS).
  const sentContext = adContextFor(context);
  const query = useQuery({
    queryKey: ['rail-ad', sentContext, session.userId],
    staleTime: railFreshMilliseconds,
    retry: 1,
    enabled: session.isKnown,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchRailAd(client, context);
    },
  });
  // Step 2: an empty rail is never worth an error on someone's page, so a failure shows none.
  if (!session.isKnown || query.data === undefined) return null;
  return query.data;
}
