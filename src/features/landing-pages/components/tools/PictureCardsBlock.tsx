/**
 * PictureCardsBlock: two to six tinted cards, each with its words and a small note beside them
 * that shows what they mean (S1-E11-92; the shape the product pages share). Two in a row from
 * 1024 px, one under it; on phones the note goes under the words. A card's line may name its
 * tint (S1-E11-93); otherwise the tints follow the card's place, so neighbours never share one.
 * Who shows it: ToolBlockView. What it calls: parsePictureCards and PictureCardNote.
 */
import { useId } from 'react';

import type { LandingBlock, LandingLanguage, LandingTint } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parsePictureCards } from '../../lib/pictureCardLines';
import { tintClassOf } from '../../lib/tints';

import { PictureCardNote } from './PictureCardNote';

/** The tints in order for cards that name none; the fifth card starts again. */
const cardTints: readonly LandingTint[] = ['yellow', 'green', 'pink', 'sky'];

/**
 * Renders the cards.
 *
 * @returns the section
 */
export function PictureCardsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  const cards = parsePictureCards(wordsOf(block, language, 'cards'));
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-10">
      <h2
        id={headingId}
        className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
      >
        {wordsOf(block, language, 'heading')}
      </h2>
      <ul className="m-0 grid list-none gap-6 p-0 lg:grid-cols-2">
        {cards.map((card, place) => (
          <li
            key={`${String(place)}-${card.title}`}
            className={`grid min-w-0 items-center gap-5 rounded-card px-5 py-6 sm:min-h-[270px] sm:grid-cols-[minmax(0,1fr)_200px] sm:gap-8 sm:p-10 ${tintClassOf(card.tint ?? cardTints[place % cardTints.length])}`}
          >
            <div className="flex min-w-0 flex-col gap-2">
              <h3 className="m-0 type-heading text-balance wrap-anywhere text-ink-heading">
                {card.title}
              </h3>
              <p className="m-0 type-body text-ink">{card.words}</p>
            </div>
            <PictureCardNote card={card} />
          </li>
        ))}
      </ul>
    </section>
  );
}
