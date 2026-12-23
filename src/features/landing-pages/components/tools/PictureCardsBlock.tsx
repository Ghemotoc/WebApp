/**
 * PictureCardsBlock: two to six tinted cards, each with its words and a small note beside them
 * that shows what they mean (S1-E11-92; the shape the product pages share). Two in a row from
 * 1024 px, one under it; on phones the note goes under the words. The tints follow the card's
 * place, so neighbours never share one.
 * Who shows it: ToolBlockView. What it calls: parsePictureCards.
 */
import { useId } from 'react';

import type { LandingBlock, LandingLanguage, LandingTint } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parsePictureCards, type PictureCard } from '../../lib/pictureCardLines';
import { tintClassOf } from '../../lib/tints';

/** The cards' tints in order; the fifth card starts again. */
const cardTints: readonly LandingTint[] = ['yellow', 'green', 'pink', 'sky'];

/** The note's own box. */
const noteClass = 'm-0 rounded-card bg-paper p-4 type-label text-ink-heading';

/**
 * The note beside a card's words: a list, names to pick from or a stage direction.
 *
 * @returns the note, or null for a card without items
 */
function CardNote({ card }: { card: PictureCard }) {
  if (card.items.length === 0) return null;
  if (card.picture === 'direction') {
    return <p className={`${noteClass} font-story font-normal italic`}>{card.items.join(' ')}</p>;
  }
  return (
    <ul className={`${noteClass} flex list-none flex-col gap-3 wrap-anywhere`}>
      {card.items.map((item, place) => (
        // In "pick" the first item is what was typed; the rest are the names offered.
        <li
          key={`${String(place)}-${item}`}
          className={card.picture === 'pick' && place === 0 ? 'font-normal' : 'font-semibold'}
        >
          {item}
        </li>
      ))}
    </ul>
  );
}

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
            className={`grid min-w-0 items-center gap-5 rounded-card px-5 py-6 sm:min-h-[270px] sm:grid-cols-[minmax(0,1fr)_200px] sm:gap-8 sm:p-10 ${tintClassOf(cardTints[place % cardTints.length])}`}
          >
            <div className="flex min-w-0 flex-col gap-2">
              <h3 className="m-0 type-heading text-balance wrap-anywhere text-ink-heading">
                {card.title}
              </h3>
              <p className="m-0 type-body text-ink">{card.words}</p>
            </div>
            <CardNote card={card} />
          </li>
        ))}
      </ul>
    </section>
  );
}
