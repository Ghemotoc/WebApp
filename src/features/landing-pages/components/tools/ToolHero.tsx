/**
 * ToolHero: a product page's opening (S1-E11-92; the shape the product pages share): a tinted
 * band with the title on the left, the introduction and the main button on the right, and under
 * them the page's try box across the band. The box is a block of its own on the page (its
 * "partner", lib/heroLook.ts), so staff edit it like any other block.
 * Who shows it: LandingHero, for a hero whose product picture is "tool" (a lazy chunk). What it
 * calls: HeroTitle, LandingJoinButton and ToolBlockView.
 */
import { wordsOf } from '../../lib/blocks';
import { tintClassOf } from '../../lib/tints';
import type { HeroLookProps } from '../HeroLooks';
import { HeroTitle } from '../HeroText';
import { LandingJoinButton } from '../LandingJoinButton';

import ToolBlockView from './ToolBlockView';

/**
 * Renders the band.
 *
 * @returns the header, or null without a hero
 */
export default function ToolHero({ hero, partner, language, hasEnded }: HeroLookProps) {
  if (hero === undefined) return null;
  const intro = wordsOf(hero, language, 'intro');
  const note = wordsOf(hero, language, 'note');
  return (
    <header
      className={`flex flex-col gap-8 rounded-card px-3 pt-8 pb-4 sm:p-10 lg:gap-12 lg:p-16 ${tintClassOf(hero.tint)}`}
    >
      <div className="grid items-end gap-5 px-2 sm:px-0 lg:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)] lg:gap-16">
        <HeroTitle hero={hero} language={language} titleSize="sm:type-display lg:type-display-2" />
        <div className="flex min-w-0 flex-col items-start gap-6">
          {intro !== '' && <p className="m-0 type-lead text-ink">{intro}</p>}
          <LandingJoinButton hero={hero} language={language} hasEnded={hasEnded} />
        </div>
      </div>
      {partner !== undefined && <ToolBlockView block={partner} language={language} />}
      {note !== '' && <p className="m-0 -mt-4 px-2 type-meta text-ink sm:px-0 lg:-mt-8">{note}</p>}
    </header>
  );
}
