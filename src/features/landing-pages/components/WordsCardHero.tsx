/**
 * WordsCardHero: the opening of a page whose hero is words only (S1-E20-14, the Plans page; Anna's
 * drawing, approved by Robert, 31 Dec 2026): a tinted band with the title, the line under it and
 * the main button on the left and a white card with a few words on the right. On phones the card
 * comes after the button.
 *
 * The card is optional: a page version without its words shows the band alone. That is how the
 * early member offer leaves the Plans page on 1 February 2027, when the version without it starts.
 * Who shows it: LandingHero, for a hero whose product picture is "words_card". What it calls:
 * HeroTitle, LandingJoinButton and BoldWords.
 */
import { cn } from '@/lib/utils';

import { wordsOf } from '../lib/blocks';
import { tintClassOf } from '../lib/tints';

import { BoldWords } from './about/BoldWords';
import type { HeroLookProps } from './HeroLooks';
import { HeroTitle } from './HeroText';
import { LandingJoinButton } from './LandingJoinButton';

/** Two columns from 1024 px, only when there is a card to stand in the second one. */
const twoColumns = 'lg:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)] lg:items-center lg:gap-16';

/**
 * Renders the band.
 *
 * @returns the header, or null without a hero
 */
export function WordsCardHero({ hero, language, hasEnded }: Omit<HeroLookProps, 'partner'>) {
  if (hero === undefined) return null;
  const intro = wordsOf(hero, language, 'intro');
  const cardWords = wordsOf(hero, language, 'showcase_text');
  return (
    <header
      className={cn(
        'grid gap-8 rounded-card px-5 py-8 sm:p-10 lg:p-16',
        cardWords !== '' && twoColumns,
        tintClassOf(hero.tint),
      )}
    >
      <div className="flex min-w-0 flex-col items-start gap-6">
        <HeroTitle hero={hero} language={language} titleSize="sm:type-display lg:type-display-2" />
        {intro !== '' && <p className="m-0 type-lead text-ink">{intro}</p>}
        <LandingJoinButton hero={hero} language={language} hasEnded={hasEnded} />
      </div>
      {cardWords !== '' && (
        <p className="m-0 min-w-0 rounded-card bg-(--surface-box-inner) p-5 type-lead text-ink-heading sm:p-8">
          <BoldWords words={cardWords} />
        </p>
      )}
    </header>
  );
}
