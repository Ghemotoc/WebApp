/**
 * LandingStay: "Why readers and writers stay" on the landing page (NEWLOOK-3b; board A02): three
 * cards, each with a coloured top and its words and link under it. Classics, free and complete
 * shows three classic covers on pink; Kind notes, by the paragraph a reader's note and the
 * writer's answer on sky; Made for classes the class points figure on yellow (the same figure as
 * the Classes tab above). Every word comes from the CMS (stay, and storyParts for the figure);
 * the block stays away while staff leave it empty. Since LANDING-FIX-1a the heading reads "What
 * you get, free" and a card's words may hold {{classicsCount}}, filled with the real number.
 * Who shows it: WebsiteHomePage. What it calls: LandingCovers and useLandingClassicsCount.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import { useLandingClassicsCount } from '@/features/landing-pages/hooks/useLandingClassicsCount';
import { fillClassicsCount } from '@/features/landing-pages/lib/classicsCount';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeStay, HomeStoryParts } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

import { LandingCovers } from './LandingCovers';

/** Each card's top colour, how its picture sits and where its link goes (the board's links). */
const cardLooks = [
  { top: 'bg-card-pink items-end', address: '/classics' },
  { top: 'bg-card-sky items-center', address: '/help' },
  { top: 'bg-card-yellow items-center', address: '/class' },
] as const;

/**
 * The picture at the top of one card.
 *
 * @param props.place - the card's place, from 0
 * @returns the picture
 */
function CardTop({
  place,
  stay,
  figure,
}: {
  place: number;
  stay: HomeStay;
  figure: { value: string; label: string } | null;
}): ReactNode {
  if (place === 0) return <LandingCovers kind="classics" coverClassName="w-24 sm:w-28" />;
  if (place === 1) {
    return (
      <div className="flex w-full flex-col gap-3">
        <p className="m-0 max-w-[85%] self-start rounded-card bg-paper px-4 py-3 text-left text-ink-heading">
          {withBrand(stay.note)}
        </p>
        <p className="m-0 max-w-[85%] self-end rounded-card bg-primary px-4 py-3 text-left text-on-primary">
          {withBrand(stay.answer)}
        </p>
      </div>
    );
  }
  if (figure === null) return null;
  return (
    <p className="m-0 flex flex-col items-center text-on-card">
      <span className="font-story type-display-1">{figure.value}</span>
      <span className="type-meta">{withBrand(figure.label)}</span>
    </p>
  );
}

/**
 * Renders the block.
 *
 * @param props.stay - the block's words from the CMS
 * @param props.parts - "Everything a story needs", for the class points figure, or undefined
 * @param props.language - the copy's language
 * @returns the section
 */
export function LandingStay({
  stay,
  parts,
  language,
}: {
  stay: HomeStay;
  parts: HomeStoryParts | undefined;
  language: string;
}) {
  // The classics card says the real number ({{classicsCount}}, LANDING-FIX-1a).
  const classicsCount = useLandingClassicsCount();
  const figure =
    parts === undefined || parts.classes.figure.trim() === ''
      ? null
      : { value: parts.classes.figure, label: parts.classes.figureLabel };
  return (
    <section
      aria-labelledby="landing-stay-heading"
      {...languageAttributes(language)}
      className="flex flex-col gap-8"
    >
      <h2
        id="landing-stay-heading"
        className="m-0 text-center type-title lg:type-display text-ink-heading"
      >
        {withBrand(stay.heading)}
      </h2>
      <ul className="m-0 grid list-none gap-6 p-0 lg:grid-cols-3">
        {stay.cards.map((card, place) => {
          const look = cardLooks[place] ?? cardLooks[0];
          return (
            <li
              key={card.title}
              className="flex flex-col overflow-hidden rounded-card border border-hairline"
            >
              <div className={`flex h-56 justify-center p-6 ${look.top}`}>
                <CardTop place={place} stay={stay} figure={figure} />
              </div>
              <div className="flex flex-1 flex-col gap-2 p-6">
                <h3 className="m-0 type-subheading text-ink-heading">{withBrand(card.title)}</h3>
                <p className="m-0 flex-1 text-ink">
                  {fillClassicsCount(withBrand(card.body), classicsCount, language)}
                </p>
                <Link to={look.address} className="mt-2 font-semibold text-link">
                  {withBrand(card.link)} <span aria-hidden="true">→</span>
                </Link>
              </div>
            </li>
          );
        })}
      </ul>
    </section>
  );
}
