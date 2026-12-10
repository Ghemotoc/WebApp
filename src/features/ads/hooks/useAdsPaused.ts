/**
 * useAdsPaused: whether every advert is switched off for now (ADS-PAUSE; Robert, 9 Dec 2026:
 * AdSense did not approve the site, so no ads until about 1,000 members post regularly, and the
 * ad placeholders come off the website).
 *
 * The database already refuses every ad while the `ads_paused` flag is on (ads_are_barred(),
 * migration 20270205100936). This hook lets a page skip the slot altogether, so it neither asks
 * for ads nor holds an empty space for one while the answer is on its way.
 * Safe default: until the flags arrive, or if they can't be read, ads count as paused, so a
 * visitor never sees a blank gap flash and close.
 * Who calls it: PageAdSlot and LazyRailAd. What it calls: useFeatureFlags().
 */
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

/**
 * Says whether ads are paused.
 *
 * @returns true while the `ads_paused` flag is on, or while the flags are unknown
 */
export function useAdsPaused(): boolean {
  const flags = useFeatureFlags();
  return flags.isOn('ads_paused', true);
}
