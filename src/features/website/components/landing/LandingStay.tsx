/**
 * LandingStay: "What you get, free" on the home page (NEWLOOK-3b; redrawn in S1-E11-85, the
 * drawing Robert approved on 23 Dec 2026): three cards, each in one color, with its picture, its
 * words and its link. Three classic covers on pink, a reader's note and the writer's answer on
 * sky, and the class points figure on yellow (the same figure as the Classes tab above). Every
 * word comes from the CMS (stay, and storyParts for the figure); the block stays away while staff
 * leave it empty. A card's words may hold {{classicsCount}}, filled with the real number
 * (LANDING-FIX-1a).
 * Who shows it: WebsiteHomePage. What it calls: LandingCovers, TalkBubbles, LandingMoreLink and
 * useLandingClassicsCount.
 */
import type { ReactNode } from 'react';

import { useLandingClassicsCount } from '@/features/landing-pages/hooks/useLandingClassicsCount';
import { fillClassicsCount } from '@/features/landing-pages/lib/classicsCount';
import { languageAttributes } from '@/lib/text-direction';
import type { HomeStay, HomeStoryParts } from '@/schemas/websiteContent';

import { withBrand } from '../../lib/brandText';

import { LandingCovers } from './LandingCovers';
import { LandingMoreLink } from './LandingMoreLink';
import { TalkBubbles } from './LandingPartPicture';

/** Each card's color and where its link goes (the board's links). */
const cardLooks = [
  { band: 'bg-card-pink', address: '/classics' },
  { band: 'bg-card-sky', address: '/help' },
  { band: 'bg-card-yellow', address: '/class' },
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
  if (place === 0) return <LandingCovers kind="classics" className="max-w-[420px] lg:max-w-none" />;
  if (place === 1) {
    return <TalkBubbles note={stay.note} answer={stay.answer} noteClassName="bg-paper" />;
  }
  if (figure === null) return null;
  return (
    <p className="m-0 flex flex-col text-on-card">
      <span className="font-story type-figure font-semibold">{figure.value}</span>
      <span>{withBrand(figure.label)}</span>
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
      className="flex flex-col gap-10"
    >
      <h2
        id="landing-stay-heading"
        className="m-0 text-center type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
      >
        {withBrand(stay.heading)}
      </h2>
      <ul className="m-0 grid list-none gap-6 p-0 lg:grid-cols-3">
        {stay.cards.map((card, place) => {
          const look = cardLooks[place] ?? cardLooks[0];
          return (
            <li
              key={card.title}
              className={`flex flex-col rounded-card px-5 py-6 text-on-card sm:p-8 ${look.band}`}
            >
              <div className="mb-8 flex min-h-[150px] flex-col justify-center gap-3 lg:h-[210px]">
                <CardTop place={place} stay={stay} figure={figure} />
              </div>
              <h3 className="m-0 mb-2 type-heading text-balance text-on-card">
                {withBrand(card.title)}
              </h3>
              <p className="m-0 mb-5 flex-1">
                {fillClassicsCount(withBrand(card.body), classicsCount, language)}
              </p>
              <LandingMoreLink to={look.address} words={withBrand(card.link)} />
            </li>
          );
        })}
      </ul>
    </section>
  );
}
