/**
 * LazyReaderSideColumn: the reader's panel column, fetched only on a window wide enough to draw it
 * (from 1024 px; bundle WIDE-1, NEWLOOK-5b).
 *
 * Why: the reader's first download has a budget (e2e/reader-performance.spec.ts, S1-E4-01b), and
 * phones and tablets never draw the panel column, so its code travels only to the windows that
 * show it, as LazyReadInSwitch does for the "Read in" switch. The paper is a sibling outside this boundary, so the text paints
 * without waiting for it.
 * Who uses it: ChapterReading. What it loads: ./ReaderSideColumn.
 */
import { lazy, Suspense } from 'react';

import type { ReaderSideColumnProps } from './ReaderSideColumn';

const ReaderSideColumn = lazy(async () => {
  const module = await import('./ReaderSideColumn');
  return { default: module.ReaderSideColumn };
});

/**
 * Renders the column once its code has arrived.
 *
 * @param props - what the column holds (see ReaderSideColumn)
 * @returns the column, or nothing while its code is on its way
 */
export function LazyReaderSideColumn(props: ReaderSideColumnProps) {
  return (
    <Suspense fallback={null}>
      <ReaderSideColumn {...props} />
    </Suspense>
  );
}
