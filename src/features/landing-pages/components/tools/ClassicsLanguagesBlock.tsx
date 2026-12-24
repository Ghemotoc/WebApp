/**
 * ClassicsLanguagesBlock: "Free classic books, in the language they were written in" (S1-E11-94;
 * Anna's drawing of 23 Dec 2026): the first words of a few classics, each in its own language, as
 * tabs. The open language stays while the tab is open, also when the page's language changes.
 * The words carry their own language (WCAG 2.2, 3.1.2), so a screen reader reads each in its voice.
 * Who shows it: ToolBlockView. What it calls: SplitBand, PlanTabs, parseClassicOpenings and
 * useTriedValue.
 */
import { useId } from 'react';
import { Link } from 'react-router';

import { ArrowRightIcon } from '@/components/icons/ArrowRightIcon';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { languageAttributes } from '@/lib/text-direction';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { wordsOf } from '../../lib/blocks';
import { firstOpeningOf, parseClassicOpenings } from '../../lib/readingSample';

import { PlanTabs } from './plan/PlanTabs';
import { SplitBand } from './SplitBand';

/**
 * Renders the band.
 *
 * @returns the section
 */
export function ClassicsLanguagesBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const idPrefix = useId();
  const linkTo = useWebsiteLink();
  const openings = parseClassicOpenings(wordsOf(block, language, 'classic_lines'));
  const [chosen, setChosen] = useTriedValue(`${block.id}-open`, String(firstOpeningOf(openings)));
  const open = Number(chosen);
  const opening = openings[open];
  return (
    <SplitBand
      block={block}
      language={language}
      underWords={
        <Link
          to={linkTo(safeLandingLink(block.link))}
          className="inline-flex min-h-6 w-fit items-center gap-2 type-label font-semibold text-link underline underline-offset-4"
        >
          {wordsOf(block, language, 'link_label')}
          <ArrowRightIcon />
        </Link>
      }
    >
      {/* The height stays, so the page doesn't jump between a short and a long opening. */}
      <div className="flex min-h-[360px] min-w-0 flex-col gap-4 rounded-card bg-paper p-4 sm:min-h-[320px] sm:p-6">
        <PlanTabs
          label={wordsOf(block, language, 'heading')}
          idPrefix={idPrefix}
          areas={openings.map(({ name, code }) => ({ name, lang: code }))}
          open={open}
          onOpen={(place) => setChosen(String(place))}
          isAlwaysRow
        />
        {opening !== undefined && (
          <div
            role="tabpanel"
            id={`${idPrefix}-panel`}
            aria-labelledby={`${idPrefix}-tab-${chosen}`}
            tabIndex={0}
            className="flex flex-col gap-4 rounded-field p-2 wrap-anywhere"
            {...languageAttributes(opening.code)}
          >
            {/* data-story-text marks the story's own type for the look check. */}
            <p data-story-text="" className="m-0 font-story type-reading text-ink">
              {opening.words}
            </p>
            <p className="m-0 type-label font-semibold text-accent">{opening.book}</p>
          </div>
        )}
      </div>
    </SplitBand>
  );
}
