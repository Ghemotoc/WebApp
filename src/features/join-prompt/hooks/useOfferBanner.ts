/**
 * useOfferBanner: the offer banner's line for a visitor (bundle PLANS-1, board A10c).
 *
 * Who calls it: components/OfferBanner.tsx, only for a visitor who isn't logged in.
 * What it calls: api/offerBanner.ts. Staff changes in Website › Offer banner read it again through
 * offerBannerKey (hooks/useJoinPromptPromotions.ts).
 */
import { useQuery } from '@tanstack/react-query';

import { getSupabaseClient } from '@/lib/supabase';

import { fetchOfferBanner } from '../api/offerBanner';

/** The query key's start; a staff change reads every language again. */
export const offerBannerKey = ['offer-banner'] as const;

/** How long a read line stays fresh: the line changes rarely, so five minutes. */
const freshForMilliseconds = 5 * 60 * 1000;

/**
 * Reads the banner line while it is wanted.
 *
 * @param isWanted - false for a member or while the flag is off, so nothing is read at all
 * @param languageCode - the interface language ("en", "ro")
 * @returns the words, or null while loading, when none is live or when it can't be read (the
 *   page works the same without the banner)
 */
export function useOfferBanner(isWanted: boolean, languageCode: string): string | null {
  const query = useQuery<string | null>({
    queryKey: [...offerBannerKey, languageCode],
    enabled: isWanted,
    staleTime: freshForMilliseconds,
    retry: false,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchOfferBanner(client, languageCode);
    },
  });
  return query.data ?? null;
}
