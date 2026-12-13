/**
 * usePremium: the one premium check on screen (story PREMIUM-1). Every premium feature asks it
 * "may this account use this feature?", so switching premium on when payments exist is one change
 * and no screen guesses.
 *
 * Who calls it: the premium features (the series Atlas, the Atlas download, Story stats), Settings ›
 * Plan and FreeLimitRefusal. What it calls: api/premium.ts (my_premium()).
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchMyPremium, type PremiumFeature } from '../api/premium';

/** The query's first key. */
export const premiumQueryKey = 'my-premium';

/**
 * Reads the premium answer once per session; it changes only when staff turn premium on.
 *
 * @returns premium (undefined while loading or signed out) and loadFailed
 */
export function useMyPremium() {
  const { userId, isKnown } = useSession();
  const query = useQuery({
    queryKey: [premiumQueryKey, userId],
    enabled: isKnown && userId !== null,
    queryFn: async () => fetchMyPremium(await requireClient()),
    staleTime: 10 * 60 * 1000,
  });
  return { premium: query.data, loadFailed: query.isError };
}

/**
 * May the signed-in account use one premium feature?
 *
 * @param feature - one of the premium features
 * @returns canUse (false while loading, so nothing premium flashes up and away; true for everyone
 *   while premium is open to all) and isKnown (the answer has arrived)
 */
export function usePremium(feature: PremiumFeature) {
  const { premium } = useMyPremium();
  return {
    canUse: premium?.features[feature] ?? false,
    isKnown: premium !== undefined,
  };
}
