/**
 * LazyRailAd: one of the wide reader's advert rails, fetched only when a rail is drawn (bundle
 * WIDE-2; board B18-ReaderWide).
 *
 * Why: the reader's first download has a budget (e2e/reader-performance.spec.ts, S1-E4-01b), and
 * rails show only from 1024 px, so their code (and the request for their ad) travels only then,
 * as LazyReaderSideColumn does for the panel column.
 * Who uses it: the reader's ReaderRow. What it loads: ./RailAd.
 */
import { lazy, Suspense } from 'react';

import type { RailAdProps } from './RailAd';

const RailAd = lazy(async () => {
  const module = await import('./RailAd');
  return { default: module.RailAd };
});

/**
 * Renders the rail once its code has arrived.
 *
 * @param props - the chapter's context and which edge (see RailAd)
 * @returns the rail, or nothing while its code is on its way
 */
export function LazyRailAd(props: RailAdProps) {
  return (
    <Suspense fallback={null}>
      <RailAd {...props} />
    </Suspense>
  );
}
