/**
 * LazySidePanelControl: the chapter bar's Side panel button, fetched only on a window wide enough
 * for a side column (bundle WIDE-1; board B18-ReaderWide).
 *
 * Why: the reader's first download has a budget (e2e/reader-performance.spec.ts, S1-E4-01b), and
 * the button shows only from 1280 px, so its code travels only to the windows that draw it, as
 * LazyReadInSwitch does for the "Read in" switch.
 * Who uses it: ChapterBar. What it loads: ./SidePanelControl.
 */
import { lazy, Suspense } from 'react';

import type { SidePanelControlProps } from './SidePanelControl';

const SidePanelControl = lazy(async () => {
  const module = await import('./SidePanelControl');
  return { default: module.SidePanelControl };
});

/**
 * Renders the button once its code has arrived.
 *
 * @param props - the side panel's state and its toggle
 * @returns the button, or nothing while its code is on its way
 */
export function LazySidePanelControl(props: SidePanelControlProps) {
  return (
    <Suspense fallback={null}>
      <SidePanelControl {...props} />
    </Suspense>
  );
}
