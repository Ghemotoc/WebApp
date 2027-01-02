/**
 * PersonFactsBlock: "Meet Robert" on the About us page (ABOUT-3, board v5.8; Robert, 19 Dec 2026,
 * 15:25 UTC): his big line ("{{productName}} is migrant and LGBTQIA+ built, led and owned", the bold
 * words in raspberry), a few words, a quiet LinkedIn button, and beside them his facts, each with
 * a raspberry line icon and a fine line between them.
 * The LinkedIn link opens his public profile; links get rel="noopener" (rule 8 asks nofollow ugc
 * only of members' links; this one is staff's).
 * Who draws it: AboutBlockView. What it calls: parseIconFacts(), BoldWords and AboutIcon.
 */
import { AboutIcon } from '@/components/icons/AboutIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { parseIconFacts } from '../../lib/aboutLines';
import { wordsOf } from '../../lib/blocks';

import { AboutSectionHeading } from './AboutSectionHeading';
import { BoldWords } from './BoldWords';

/**
 * Renders the section.
 *
 * @returns the section
 */
export function PersonFactsBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const words = (field: string) => wordsOf(block, language, field);
  const statement = words('statement');
  const linkLabel = words('link_label');
  return (
    <section className="grid items-start gap-12 lg:grid-cols-2 lg:gap-14">
      <div className="flex min-w-0 flex-col gap-6">
        <AboutSectionHeading heading={words('heading')} />
        {statement !== '' && (
          <p className="m-0 font-heading type-h2 wrap-break-word hyphens-auto text-ink-heading sm:hyphens-manual">
            <BoldWords words={statement} boldClassName="font-semibold text-link" />
          </p>
        )}
        {words('body') !== '' && <p className="m-0 type-long text-ink">{words('body')}</p>}
        {linkLabel !== '' && (
          <a
            href={safeLandingLink(block.link)}
            rel="noopener"
            className={buttonClassName({ variant: 'secondary' }, 'w-fit')}
          >
            {linkLabel}
            <AboutIcon name="link" size={20} />
          </a>
        )}
      </div>
      <ul className="m-0 flex list-none flex-col p-0">
        {parseIconFacts(words('fact_lines')).map((fact) => (
          <li
            key={fact.words}
            className="flex items-start gap-4 border-b border-hairline py-4 first:pt-0"
          >
            <AboutIcon name={fact.icon} className="shrink-0 text-link" />
            <p className="m-0 type-long text-ink">{fact.words}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}
