/**
 * AdBox: one filled ad slot, as on the board AdFormats (bundle SPONSORS, part a1; story S1-E12-01).
 *
 * What it shows: the label pill ("Ad" or "Sponsored"), which the slot adds so no creative can
 * leave it out (criterion 3; Q7); the creative; and "Why this ad?" below the box, which opens a
 * short explanation: what about the page the ad matches, and that nothing about the reader was
 * used. Our own ad has no pill, because it only sat above the heading (S1-E20-21; Robert,
 * 14 Dec 2026): "Why this ad?" says that it is one of the site's own pages.
 * The box keeps its format's size (a wide banner at least 120 px tall, 100 px on phones; a
 * portrait only from 1200 px wide; a side box the width of its column, also only from 1200 px; a
 * card the size of a story card), so the page doesn't jump when the ad arrives (criterion 9).
 * Who shows it: PageAdSlot. What it calls: AdCreative (HouseAdCreative, SponsorAdCreative from
 * part b3 or NetworkAdCreative from part d) and lib/whyThisAd.ts.
 */
import { useId, useState } from 'react';
import { useTranslation } from 'react-i18next';

import type { PageAdSlot, SlotAd } from '@/schemas/ads';

import { whyThisAd } from '../lib/whyThisAd';
import { useAdsTranslation } from '../registerAdsTranslations';

import { HouseAdCreative } from './HouseAdCreative';
import { NetworkAdCreative } from './NetworkAdCreative';
import { SponsorAdCreative } from './SponsorAdCreative';

/** The size and layout of each format, written out in full so Tailwind can find them. */
const formatClasses: Record<PageAdSlot['format'], string> = {
  wide: 'w-full max-w-[970px] min-h-[120px] max-[700px]:min-h-[100px] flex-row flex-wrap items-center',
  portrait: 'w-[300px] h-[600px] flex-col items-start',
  // A side box fills its column, as board A03 draws the hub's (HUBMATCH, DESIGN, 29 Nov 2026).
  side_box: 'w-full min-h-[250px] flex-col items-start',
  // A card fills its grid cell like a story card (up to 248 px), so two fit on a phone (G7e).
  list_card: 'w-full max-w-[248px] min-h-[264px] flex-col items-start',
};

/** Portraits and side boxes live in the desktop side column only (1200 px and wider). */
const wrapperClasses: Record<PageAdSlot['format'], string> = {
  wide: 'flex w-full flex-col items-center',
  portrait: 'hidden flex-col min-[1200px]:flex',
  side_box: 'hidden flex-col min-[1200px]:flex',
  list_card: 'flex flex-col',
};

/** The label pill's words when somebody else placed the ad (common.json). */
const labelKeys = {
  ad: 'ads.labelAd',
  sponsored: 'ads.labelSponsored',
} as const;

/**
 * The creative for the ad's kind: a sponsor's, the network's or one of our own.
 *
 * @param props.ad - the slot's ad
 * @param props.isStacked - true in a narrow slot
 * @returns the creative
 */
function AdCreative({ ad, isStacked }: { ad: SlotAd; isStacked: boolean }) {
  if (ad.kind === 'sponsor') return <SponsorAdCreative ad={ad} isStacked={isStacked} />;
  if (ad.kind === 'network') return <NetworkAdCreative ad={ad} isStacked={isStacked} />;
  return <HouseAdCreative ad={ad} isStacked={isStacked} />;
}

/**
 * "Why this ad?" and its explanation, which opens and closes in place.
 *
 * @param props.slot - the slot, with what it matched
 * @returns the button and, when open, the explanation
 */
function WhyThisAd({ slot }: { slot: PageAdSlot }) {
  const { t, i18n } = useAdsTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const explanationId = useId();
  return (
    <div className="flex flex-col">
      <button
        type="button"
        aria-expanded={isOpen}
        aria-controls={explanationId}
        onClick={() => setIsOpen((open) => !open)}
        className="inline-flex min-h-11 items-center gap-2 self-start border-0 bg-transparent p-0 type-body font-semibold text-link"
      >
        {t('why.button')}
      </button>
      <p
        id={explanationId}
        hidden={!isOpen}
        className="m-0 max-w-[60ch] rounded-field border border-border bg-surface px-4 py-3 type-body leading-relaxed text-ink"
      >
        {whyThisAd(t, slot, i18n.language)}
      </p>
    </div>
  );
}

/**
 * Renders a filled slot.
 *
 * @param props.slot - the slot and its ad (ad is never null here)
 * @returns the slot, marked as an advertisement for screen readers
 */
export function AdBox({ slot }: { slot: PageAdSlot }) {
  const { t } = useTranslation();
  const ad = slot.ad;
  if (ad === null) return null;
  const isStacked = slot.format !== 'wide';
  return (
    <aside
      aria-label={t('ads.regionLabel')}
      data-ad={slot.format}
      className={`gap-1 ${wrapperClasses[slot.format]}`}
    >
      <div
        className={`box-border flex gap-3 rounded-card border border-border bg-surface px-4 py-4 ${formatClasses[slot.format]}`}
      >
        {ad.label !== 'house' && (
          <span className="inline-flex h-6 flex-none items-center justify-center rounded-full border border-(--pill-neutral-border) bg-(--pill-neutral-bg) px-3 type-meta leading-none font-semibold tracking-[0.12em] text-(--pill-neutral-text) uppercase">
            {t(labelKeys[ad.label])}
          </span>
        )}
        <AdCreative ad={ad} isStacked={isStacked} />
      </div>
      <WhyThisAd slot={slot} />
    </aside>
  );
}
