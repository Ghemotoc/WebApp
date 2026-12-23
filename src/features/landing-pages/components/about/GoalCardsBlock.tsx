/**
 * GoalCardsBlock: "The UN goals we work towards" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 16:09-16:14 UTC: goals 4, 5, 8, 10 and 16, with the UN's official icons in
 * their official colours, and the line "{{productName}} is a supporter of the United Nations Sustainable
 * Development Goals"). Five cards across; under 1024 px one a row with the icon beside the words.
 * Each has the goal's icon, its name and how the product works towards it, its target in bold,
 * all in white on the icon's own colour, by day and at night (ABOUT-5; Robert, 22 Dec 2026,
 * 20:26 UTC). Goal 5's official colour gives white 3.8:1, under WCAG AA's 4.5:1 for text this
 * size: Robert chose the flat colour for that one card (22 Dec 2026, 20:33 UTC), so the browser
 * check leaves out that card alone (e2e/support/accessibility.ts, data-contrast-exception).
 * The icons are the UN's files, unchanged, as the UN's guidelines for the goals ask; only the
 * 2 px pale edge of each file is clipped off. They are decoration beside the goal's written name,
 * so they have no alt text.
 * Who draws it: AboutBlockView. What it calls: parseGoals(), BoldWords and AboutSectionHeading.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { parseGoals, type AboutGoal, type AboutGoalNumber } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutSectionHeading } from './AboutSectionHeading';
import { BoldWords } from './BoldWords';

/**
 * The file of a goal's icon: "sdg-04.jpg" for goal 4.
 *
 * @param goalNumber - the goal's number as written
 * @returns the address of its icon
 */
function goalIconOf(goalNumber: string): string {
  return `/about/sdg-${goalNumber.padStart(2, '0')}.jpg`;
}

/** Each goal card's fill: the colour at the foot of its icon (src/styles/tokens.css). */
const goalFills: Record<AboutGoalNumber, string> = {
  '4': 'bg-(--sdg-4)',
  '5': 'bg-(--sdg-5)',
  '8': 'bg-(--sdg-8)',
  '10': 'bg-(--sdg-10)',
  '16': 'bg-(--sdg-16)',
};

/**
 * One goal: its icon and, in white on the icon's colour, its name and words.
 *
 * @returns the list item
 */
function GoalCard({ goal }: { goal: AboutGoal }) {
  return (
    <li
      data-goal={goal.number}
      // Robert's explicit choice for goal 5 only, 22 Dec 2026, 20:33 UTC (see the header).
      data-contrast-exception={goal.number === '5' ? '' : undefined}
      className={`grid grid-cols-[112px_minmax(0,1fr)] content-start items-start overflow-hidden rounded-card text-on-footer lg:flex lg:flex-col ${goalFills[goal.number]}`}
    >
      <img
        src={goalIconOf(goal.number)}
        alt=""
        width={400}
        height={400}
        className="row-span-2 block aspect-square h-auto w-28 [clip-path:inset(2px)] lg:w-full"
      />
      <h3 className="m-0 mx-4 mt-3 font-heading type-card-title text-on-footer wrap-anywhere lg:mx-5 lg:mt-5">
        {goal.name}
      </h3>
      <p className="m-0 px-4 pt-1 pb-3 type-body lg:px-5 lg:pt-2 lg:pb-6">
        <BoldWords words={goal.words} boldClassName="font-semibold" />
      </p>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function GoalCardsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const words = (field: string) => wordsOf(block, language, field);
  const note = words('note');
  const linkLabel = words('link_label');
  return (
    <section className="flex flex-col">
      <AboutSectionHeading heading={words('heading')} intro={words('intro')} />
      <ul className="m-0 mt-10 grid list-none gap-4 p-0 lg:grid-cols-5">
        {parseGoals(words('goals')).map((goal) => (
          <GoalCard key={goal.number} goal={goal} />
        ))}
      </ul>
      {(note !== '' || linkLabel !== '') && (
        <p className="m-0 mt-6 max-w-none type-body text-ink">
          {note}{' '}
          {linkLabel !== '' && (
            <a href={safeLandingLink(block.link)} rel="noopener" className="text-link underline">
              {linkLabel}
            </a>
          )}
        </p>
      )}
    </section>
  );
}
