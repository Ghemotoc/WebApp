/**
 * LazyRailAd: one of the wide reader's advert rails, fetched only when a rail is drawn (bundle
 * WIDE-2; board B18-ReaderWide).
 *
 * Why: the reader's first download has a budget (e2e/reader-performance.spec.ts, S1-E4-01b), and
 * rails show only on wide windows without the side column, so their code (and the request for
 * their ad) travels only then, as LazySidePanelControl does for the Side panel button.
 * While ads are paused (ADS-PAUSE; Robert, 9 Dec 2026) it loads nothing: no code, no ad request.
 * Who uses it: the reader's ReaderRow. What it calls: useAdsPaused(); what it loads: ./RailAd.
 */
import { lazy, Suspense } from 'react';

import { useAdsPaused } from '../hooks/useAdsPaused';

import type { RailAdProps } from './RailAd';

const RailAd = lazy(async () => {
  const module = await import('./RailAd');
  return { default: module.RailAd };
});

/**
 * Renders the rail once its code has arrived.
 *
 * @param props - the chapter's context and which edge (see RailAd)
 * @returns the rail, or nothing while ads are paused or its code is on its way
 */
export function LazyRailAd(props: RailAdProps) {
  // Step 1: while ads are paused, fetch neither the rail's code nor its ad (ADS-PAUSE).
  const areAdsPaused = useAdsPaused();
  if (areAdsPaused) return null;
  // Step 2: otherwise draw the rail once its code arrives.
  return (
    <Suspense fallback={null}>
      <RailAd {...props} />
    </Suspense>
  );
}
