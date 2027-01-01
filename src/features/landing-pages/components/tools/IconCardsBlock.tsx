/**
 * IconCardsBlock: two to four short cards, each with an icon on a white tile, a title, a few words
 * and, when staff wrote any, links to our own pages (S1-E20-22, Where to post; the drawing approved
 * by Robert, 31 Dec 2026). Side by side from 1024 px and two in a row from 600 px.
 *
 * On a phone each card is a row that opens (PhoneFold). The first starts open under a heading, so
 * a reader sees what the rows hold. Without a visible heading every row starts closed, because
 * the titles themselves are then the list to choose from.
 * Staff can keep the cards open on phones, one under the other (S1-E20-16, Team up with us), for a
 * page short enough to read at a glance.
 * Who shows it: ToolBlockView. What it calls: parseIconCards, PhoneFold and AboutIcon.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { AboutIcon } from '@/components/icons/AboutIcon';
import { useIsPhoneWidth } from '@/components/ui/useIsPhoneWidth';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { cn } from '@/lib/utils';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parseIconCards, type IconCard } from '../../lib/iconCardLines';
import { tintClassOf } from '../../lib/tints';
import { PhoneFold } from '../PhoneFold';

/**
 * The card's background: its tint, or the plain box color.
 *
 * @returns the class
 */
function cardTintClass(card: IconCard): string {
  return card.tint === undefined ? 'bg-surface' : tintClassOf(card.tint);
}

/**
 * The icon on its white tile; decoration, because the title says the same.
 *
 * @returns the tile
 */
function IconTile({ card, isSmall }: { card: IconCard; isSmall: boolean }) {
  return (
    <span
      className={cn(
        'inline-flex shrink-0 items-center justify-center rounded-field bg-(--surface-box-inner) text-ink-heading',
        isSmall ? 'size-9' : 'size-14',
      )}
    >
      <AboutIcon name={card.icon} size={isSmall ? 20 : 24} />
    </span>
  );
}

/**
 * The card's words with its links under them.
 *
 * @returns the words and the links
 */
function CardWords({ card }: { card: IconCard }) {
  const linkTo = useWebsiteLink();
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 type-body wrap-anywhere text-ink">{card.words}</p>
      {card.links.length > 0 && (
        <ul className="m-0 flex list-none flex-wrap gap-x-5 gap-y-2 p-0">
          {card.links.map((link) => (
            <li key={link.address} className="min-w-0">
              <Link
                to={linkTo(link.address)}
                className="inline-flex min-h-6 items-center type-label font-semibold wrap-anywhere text-ink-heading underline underline-offset-4"
              >
                {link.name}
              </Link>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

/**
 * The cards as rows that open, for phones.
 *
 * @returns the list
 */
function FoldedCards({ cards, hasOpenFirst }: { cards: IconCard[]; hasOpenFirst: boolean }) {
  return (
    <ul className="m-0 flex list-none flex-col gap-2 p-0">
      {cards.map((card, place) => (
        <li key={card.title}>
          <PhoneFold
            isOpenAtFirst={hasOpenFirst && place === 0}
            className={cn('rounded-field px-4', cardTintClass(card))}
            summary={
              <>
                <IconTile card={card} isSmall />
                <h3 className="m-0 min-w-0 type-card-title wrap-anywhere text-ink-heading">
                  {card.title}
                </h3>
              </>
            }
          >
            <CardWords card={card} />
          </PhoneFold>
        </li>
      ))}
    </ul>
  );
}

/**
 * The cards side by side, for tablets and computers.
 *
 * @returns the list
 */
function OpenCards({ cards }: { cards: IconCard[] }) {
  return (
    <ul
      className={cn(
        'm-0 grid list-none gap-4 p-0 sm:gap-6',
        cards.length === 3
          ? 'md:grid-cols-3'
          : 'sm:grid-cols-2 lg:grid-cols-[repeat(auto-fit,minmax(200px,1fr))]',
      )}
    >
      {cards.map((card) => (
        <li
          key={card.title}
          className={cn(
            'flex min-w-0 flex-col items-start gap-5 rounded-card p-6',
            cardTintClass(card),
          )}
        >
          <IconTile card={card} isSmall={false} />
          <div className="flex min-w-0 flex-col gap-2">
            <h3 className="m-0 type-heading wrap-anywhere text-ink-heading">{card.title}</h3>
            <CardWords card={card} />
          </div>
        </li>
      ))}
    </ul>
  );
}

/**
 * Renders the cards under their heading and line.
 *
 * @returns the section
 */
export function IconCardsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const headingId = useId();
  const isPhone = useIsPhoneWidth();
  const cards = parseIconCards(wordsOf(block, language, 'icon_lines'));
  const body = wordsOf(block, language, 'body');
  const isHeadingHidden = block.heading_hidden === true;
  return (
    <section aria-labelledby={headingId} className="flex flex-col gap-4 sm:gap-6">
      <div className={cn('flex flex-col gap-3', isHeadingHidden && 'sr-only')}>
        <h2 id={headingId} className="m-0 type-heading text-ink-heading sm:type-title">
          {wordsOf(block, language, 'heading')}
        </h2>
        {body !== '' && <p className="m-0 type-long text-ink">{body}</p>}
      </div>
      {isPhone && block.cards_open !== true ? (
        <FoldedCards cards={cards} hasOpenFirst={!isHeadingHidden} />
      ) : (
        <OpenCards cards={cards} />
      )}
    </section>
  );
}
