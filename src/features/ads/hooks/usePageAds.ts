/**
 * usePageAds: the ad slots of one page (bundle SPONSORS, part a1; story S1-E12-01; who sees ads
 * from bundle G7e).
 *
 * Every reader sees non-personalised ads, visitors included (ADS; Robert, 2 Dec 2026, replacing
 * G7e's "no ads for visitors"); the server leaves them out in class spaces, on class-only stories
 * and for ad-free readers. Only the page's own context is sent (S1-E12-01 criterion 2), and the
 * answer is kept for a few minutes per page, context and account, because an ad-free reader's
 * answer differs from everyone else's.
 * Who calls it: PageAdSlot on every page with an ad. What it calls next: useSession() and
 * fetchPageAds() in api/ads.ts.
 */
import { useQuery } from '@tanstack/react-query';

import { useSession } from '@/features/auth/hooks/useSession';
import { getSupabaseClient } from '@/lib/supabase';
import type { AdPageContext, AdPageKey, PageAdSlot } from '@/schemas/ads';

import { adContextFor, fetchPageAds } from '../api/ads';

/** Ads change at most once a day; five minutes keeps a page's two slots steady while reading. */
const adsFreshMilliseconds = 5 * 60 * 1000;

/** What the hook answers: whether the slots are still on their way, and the slots. */
export interface PageAdsState {
  /** True while it isn't known yet whether this page shows ads, or while they load. */
  isPending: boolean;
  /** The page's slots; empty where no ad may show (a class space); undefined on error. */
  data: PageAdSlot[] | undefined;
}

/**
 * Reads the page's slots once per page, context and account, for visitors and members alike.
 *
 * @param pageKey - which page
 * @param context - the page's category, tag and language, and its space or story
 * @returns whether the slots are pending, and the slots
 */
export function usePageAds(pageKey: AdPageKey, context: AdPageContext = {}): PageAdsState {
  const session = useSession();
  // Step 1: ask the server once we know who reads (signed in or not), since an ad-free reader's
  // answer differs; visitors get ads too (ADS; Robert, 2 Dec 2026).
  const sentContext = adContextFor(context);
  const query = useQuery({
    queryKey: ['page-ads', pageKey, sentContext, session.userId],
    staleTime: adsFreshMilliseconds,
    retry: 1,
    enabled: session.isKnown,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchPageAds(client, pageKey, context);
    },
  });
  // Step 2: until the session is known, the slots count as on their way.
  if (!session.isKnown) return { isPending: true, data: undefined };
  return { isPending: query.isPending, data: query.data };
}
