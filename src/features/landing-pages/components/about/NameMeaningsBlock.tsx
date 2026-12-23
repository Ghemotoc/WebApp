/**
 * NameMeaningsBlock: "What's in a name" on the About us page (ABOUT-3, board v5.8; Robert, 19 Dec
 * 2026, 16:32-16:33 UTC): four picture tiles, each in its own tint with no border; pressing one
 * shows its name and meaning under the tiles, and the others fade to 55% so the chosen one stands
 * out; none is picked at first, and pressing the picked one again puts it back.
 * Beside them, the tangle line on pink with the unravelling yarn.
 * Each tile is a toggle button named by its meaning's name (aria-pressed), and the panel under
 * the tiles is a polite live region, so a screen reader hears the meaning too.
 * Who draws it: AboutBlockView. What it calls: parseMeanings() and AboutSectionHeading.
 */
import { useState } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { parseMeanings, type AboutMeaning } from '../../lib/aboutLines';
import { aboutTintOf } from '../../lib/aboutTints';
import { wordsOf } from '../../lib/blocks';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { AboutSectionHeading } from './AboutSectionHeading';

/** What the tiles need. */
interface MeaningTilesProps {
  meanings: AboutMeaning[];
  picked: number | null;
  panelId: string;
  onPick: (position: number) => void;
}

/**
 * The picture tiles: toggle buttons named by each meaning's name; the unpicked ones fade once
 * one is picked.
 *
 * @returns the group of tiles
 */
function MeaningTiles({ meanings, picked, panelId, onPick }: MeaningTilesProps) {
  const { t } = useLandingPageTranslation();
  return (
    <div
      role="group"
      aria-label={t('about.meaningsLabel')}
      className="mt-10 grid grid-cols-2 gap-3 min-[600px]:grid-cols-4"
    >
      {meanings.map((meaning, position) => (
        <button
          key={meaning.name}
          type="button"
          aria-pressed={picked === position}
          aria-controls={panelId}
          aria-label={meaning.name}
          onClick={() => onPick(position)}
          className={`flex aspect-square items-center justify-center rounded-card p-4 transition-opacity ${aboutTintOf(position)} ${picked !== null && picked !== position ? 'opacity-55' : ''}`}
        >
          <img
            src={`/about/${meaning.picture}.webp`}
            alt=""
            width={96}
            height={96}
            className="aspect-square w-4/5 max-w-24 object-contain"
          />
        </button>
      ))}
    </div>
  );
}

/**
 * The tangle line on pink, over the unravelling yarn.
 *
 * @returns the figure
 */
function TangleQuote({ quote }: { quote: string }) {
  return (
    <figure className="m-0 flex flex-col gap-6 rounded-card bg-card-pink p-6 text-on-card sm:p-12">
      <blockquote className="m-0 font-heading type-heading text-ink-heading sm:type-title">
        {quote}
      </blockquote>
      <img src="/about/unravel.webp" alt="" width={1100} height={283} className="h-auto w-full" />
    </figure>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function NameMeaningsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const [picked, setPicked] = useState<number | null>(null);
  const meanings = parseMeanings(wordsOf(block, language, 'meanings'));
  const quote = wordsOf(block, language, 'quote');
  const panelId = `${block.id}-meaning`;
  const chosen = picked === null ? undefined : meanings[picked];
  return (
    <section className="grid items-start gap-12 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.2fr)]">
      <div className="flex min-w-0 flex-col">
        <AboutSectionHeading
          heading={wordsOf(block, language, 'heading')}
          intro={wordsOf(block, language, 'intro')}
        />
        <MeaningTiles
          meanings={meanings}
          picked={picked}
          panelId={panelId}
          onPick={(position) => setPicked((current) => (current === position ? null : position))}
        />
        {/* From 1024 px the panel keeps its place beside the quote; under it, an empty panel would
            leave a gap before the quote, so it takes no room until a tile is pressed (ABOUT-5). */}
        <div
          id={panelId}
          aria-live="polite"
          className="type-long text-ink not-empty:mt-5 not-empty:min-h-21 lg:mt-5 lg:min-h-21"
        >
          {chosen !== undefined && (
            <>
              <strong className="mb-1 block font-heading type-subheading text-ink-heading">
                {chosen.name}
              </strong>
              {chosen.meaning}
            </>
          )}
        </div>
      </div>
      {quote !== '' && <TangleQuote quote={quote} />}
    </section>
  );
}
