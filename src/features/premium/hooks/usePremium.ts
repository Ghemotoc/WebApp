/**
 * usePremium: the one premium check on screen (story PREMIUM-1). Every premium feature asks it
 * "may this account use this feature?", so switching premium on when payments exist is one change
 * and no screen guesses.
 *
 * Who calls it: the premium features (the series Atlas, the Atlas download, Story stats) and the
 * Atlas lists that show a free limit. What it calls: api/premium.ts (my_premium()).
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchMyPremium, type FreeLimitKind, type PremiumFeature } from '../api/premium';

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
 * @returns canUse (false while loading, so nothing premium flashes up and away), openToAll (the
 *   "Free while we test" notice shows while it is true) and isKnown (the answer has arrived)
 */
export function usePremium(feature: PremiumFeature) {
  const { premium } = useMyPremium();
  return {
    canUse: premium?.features[feature] ?? false,
    openToAll: premium?.openToAll ?? false,
    isKnown: premium !== undefined,
  };
}

/**
 * Where one kind of Atlas item stands against the free plan's limit.
 *
 * @param kind - characters, world_entries, ideas, detail_groups or acts
 * @param count - how many the story has now
 * @returns state: 'none' (premium, or within the limit while open to all, or still loading),
 *   'overWhileTesting' (past the free limit while premium is open to all: the "Free while we
 *   test" notice), 'counting' (premium closed, within the limit: "3 of 5 on the free plan") or
 *   'atLimit' (premium closed and full: the Premium note); and the limit itself
 */
export function useFreeLimit(kind: FreeLimitKind, count: number) {
  const { premium } = useMyPremium();
  const limit = premium?.freeLimits[kind] ?? 0;
  if (premium === undefined) return { state: 'none' as const, limit };
  // Step 1: while premium is open to everyone, nothing is limited; past the free limit a small
  // notice says it will be part of premium later (board E44, "Now: a limit while we test").
  if (premium.openToAll) {
    return { state: count > limit ? ('overWhileTesting' as const) : ('none' as const), limit };
  }
  // Step 2: premium writers have no limit.
  if (premium.features.atlas_unlimited) return { state: 'none' as const, limit };
  // Step 3: a free writer sees the count, and the Premium note once the limit is met.
  return { state: count >= limit ? ('atLimit' as const) : ('counting' as const), limit };
}
