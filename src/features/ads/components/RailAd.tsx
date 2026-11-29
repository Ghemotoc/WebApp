/**
 * RailAd: one of the wide reader's two thin advert rails, 160 × 600 (bundle WIDE-2; board
 * B18-ReaderWide, approved by Robert, 27 Nov 2026, 17:47 UTC).
 *
 * The rail shows the ad network's ad only (reader_rail_ad(), on once AdSense is live) under the
 * same "Ad" pill as every other ad (criterion 3; Q7). Where it sits and when it shows (two from
 * about 1200 px, the right one only from about 1000 px, none below, and never beside the side
 * column) is the reader's job: it passes the classes. The rail stays in view as the reader
 * scrolls and never covers the text, because it has its own column beside the paper.
 * Who shows it: the reader's ReaderRow. What it calls: NetworkAdCreative.
 */
import { useTranslation } from 'react-i18next';

import type { SlotAd } from '@/schemas/ads';

import { NetworkAdCreative } from './NetworkAdCreative';

/**
 * Renders one rail.
 *
 * @param props.ad - the network's ad from reader_rail_ad()
 * @param props.className - where the rail sits (the reader's rail classes)
 * @returns the rail
 */
export function RailAd({ ad, className }: { ad: SlotAd; className: string }) {
  const { t } = useTranslation();
  return (
    <div data-ad="rail" className={className}>
      <div className="flex w-[160px] flex-col items-start gap-2">
        <span className="inline-flex h-6 flex-none items-center justify-center rounded-full border border-(--pill-neutral-border) bg-(--pill-neutral-bg) px-3 type-meta leading-none font-semibold tracking-[0.12em] text-(--pill-neutral-text) uppercase">
          {t('ads.labelAd')}
        </span>
        <NetworkAdCreative ad={ad} isStacked isRail />
      </div>
    </div>
  );
}
