/**
 * SideCardHero: the opening of a page on the shared page drawing (epic S1-E20): a tinted band with
 * the title, the line under it and the main button on the left and a white card on the right. On
 * phones the card comes after the button. S1-E20-22 (Where to post) built it; S1-E20-14 (Plans) made
 * the card optional, and a band without one is a single column.
 * Who shows it: LandingHero and WordsCardHero, which pass the card. What it calls: HeroTitle and LandingJoinButton.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';

import { wordsOf } from '../lib/blocks';
import { tintClassOf } from '../lib/tints';

import type { HeroLookProps } from './HeroLooks';
import { HeroTitle } from './HeroText';
import { LandingJoinButton } from './LandingJoinButton';

/** Two columns from 1024 px, only when there is a card to stand in the second one. */
const twoColumns = 'lg:grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)] lg:items-center lg:gap-16';

/** What the band needs: the hero's words and the card beside them, or null for none. */
interface SideCardHeroProps extends Pick<HeroLookProps, 'hero' | 'language' | 'hasEnded'> {
  card: ReactNode;
}

/**
 * Renders the band.
 *
 * @returns the header, or null without a hero
 */
export function SideCardHero({ hero, language, hasEnded, card }: SideCardHeroProps) {
  if (hero === undefined) return null;
  const intro = wordsOf(hero, language, 'intro');
  return (
    <header
      className={cn(
        'grid gap-8 rounded-card px-4 py-6 sm:p-10 lg:p-16',
        card !== null && twoColumns,
        tintClassOf(hero.tint),
      )}
    >
      <div className="flex min-w-0 flex-col items-start gap-5 lg:gap-6">
        <HeroTitle
          hero={hero}
          language={language}
          titleSize="max-w-full max-[359px]:type-h2 sm:type-display lg:type-display-2"
        />
        {intro !== '' && <p className="m-0 type-lead text-ink">{intro}</p>}
        <LandingJoinButton hero={hero} language={language} hasEnded={hasEnded} />
      </div>
      {card}
    </header>
  );
}
