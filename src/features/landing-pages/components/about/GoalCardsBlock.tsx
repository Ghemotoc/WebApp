/**
 * GoalCardsBlock: "The UN goals we work towards" on the About us page (ABOUT-3, board v5.8;
 * Robert, 19 Dec 2026, 16:09-16:14 UTC: goals 4, 5, 8, 10 and 16, with the UN's official icons in
 * their official colours, and the line "{{productName}} is a supporter of the United Nations Sustainable
 * Development Goals"). Five cards across (two on tablets; on phones the icon sits beside the
 * words), each the goal's icon, its name and how the product works towards it, its target in bold.
 * The icons are the UN's files, unchanged, as the UN's guidelines for the goals ask; they are
 * decoration beside the goal's written name, so they have no alt text.
 * Who draws it: AboutBlockView. What it calls: parseGoals(), BoldWords and AboutSectionHeading.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { parseGoals } from '../../lib/aboutLines';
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
      <ul className="m-0 mt-10 grid list-none gap-4 p-0 min-[600px]:grid-cols-2 lg:grid-cols-5">
        {parseGoals(words('goals')).map((goal) => (
          <li
            key={goal.number}
            className="box-surface grid grid-cols-[112px_minmax(0,1fr)] items-start overflow-hidden rounded-card min-[600px]:flex min-[600px]:flex-col"
          >
            <img
              src={goalIconOf(goal.number)}
              alt=""
              width={400}
              height={400}
              className="row-span-2 block aspect-square h-auto w-28 min-[600px]:w-full"
            />
            <h3 className="m-0 mx-4 mt-3 font-heading type-card-title text-ink-heading min-[600px]:mx-5 min-[600px]:mt-5">
              {goal.name}
            </h3>
            <p className="m-0 px-4 pt-1 pb-3 type-body text-ink min-[600px]:px-5 min-[600px]:pt-2 min-[600px]:pb-5">
              <BoldWords words={goal.words} boldClassName="font-semibold text-ink-heading" />
            </p>
          </li>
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
