/**
 * WordsCardHero: the opening of a page whose hero is words only (S1-E20-14, the Plans page; Anna's
 * drawing, approved by Robert, 31 Dec 2026): the shared tinted band with a few words in its white
 * card.
 *
 * The card is optional: a page version without its words shows the band alone. That is how the
 * early member offer leaves the Plans page on 1 February 2027, when the version without it starts.
 * Who shows it: LandingHero, for a hero whose product picture is "words_card". What it calls:
 * SideCardHero and BoldWords.
 */
import { wordsOf } from '../lib/blocks';

import { BoldWords } from './about/BoldWords';
import type { HeroLookProps } from './HeroLooks';
import { SideCardHero } from './SideCardHero';

/**
 * Renders the band, with the card when staff wrote its words.
 *
 * @returns the header, or null without a hero
 */
export function WordsCardHero({ hero, language, hasEnded }: Omit<HeroLookProps, 'partner'>) {
  const cardWords = hero === undefined ? '' : wordsOf(hero, language, 'showcase_text');
  const card =
    cardWords === '' ? null : (
      <p className="m-0 min-w-0 rounded-card bg-(--surface-box-inner) p-5 type-lead text-ink-heading sm:p-8">
        <BoldWords words={cardWords} />
      </p>
    );
  return <SideCardHero hero={hero} language={language} hasEnded={hasEnded} card={card} />;
}
