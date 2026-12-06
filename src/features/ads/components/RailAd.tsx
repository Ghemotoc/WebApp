/**
 * RailAd: one of the wide reader's two thin advert rails, 160 × 600 (bundle WIDE-2; board
 * B18-ReaderWide, approved by Robert, 27 Nov 2026, 17:47 UTC).
 *
 * The rail shows the ad network's ad only (reader_rail_ad(), on once AdSense is live) under the
 * same "Ad" pill as every other ad (criterion 3; Q7), and draws nothing until then. It reads the
 * ad itself, so the reader's first download carries none of this: the reader fetches this file
 * (LazyRailAd) only on a window with room for rails. Where it sits (both from 1280 px, the right
 * one from 1024 px, an open panel in the right one's place; boards B02 and B18) is the reader's
 * CSS (.tmc-reader-rail in styles/index.css); it stays in view as the reader scrolls and never
 * covers the text, because it has its own grid column beside the text.
 * Who shows it: the reader's ReaderRow, through LazyRailAd. What it calls: useRailAd and
 * NetworkAdCreative.
 */
import { useTranslation } from 'react-i18next';

import type { AdPageContext } from '@/schemas/ads';

import { useRailAd } from '../hooks/useRailAd';

import { NetworkAdCreative } from './NetworkAdCreative';

/** What a rail needs. */
export interface RailAdProps {
  /** The chapter's story and language, never anything about the reader. */
  context: AdPageContext;
  /** Which edge: left from 1280 px, right from 1024 px. */
  side: 'left' | 'right';
}

/**
 * Renders one rail, or nothing while AdSense isn't live or no ad may show.
 *
 * @param props.context - the chapter's story and language
 * @param props.side - which edge of the reader's row
 * @returns the rail, or nothing
 */
export function RailAd({ context, side }: RailAdProps) {
  const { t } = useTranslation();
  const ad = useRailAd(context);
  if (ad === null) return null;
  return (
    <div data-ad="rail" className={`tmc-reader-rail tmc-reader-rail--${side}`}>
      <div className="flex w-[160px] flex-col items-start gap-2">
        <span className="inline-flex h-6 flex-none items-center justify-center rounded-full border border-(--pill-neutral-border) bg-(--pill-neutral-bg) px-3 type-meta leading-none font-semibold tracking-[0.12em] text-(--pill-neutral-text) uppercase">
          {t('ads.labelAd')}
        </span>
        <NetworkAdCreative ad={ad} isStacked isRail />
      </div>
    </div>
  );
}
