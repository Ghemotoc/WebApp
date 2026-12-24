/**
 * SplitBand: a tinted band with its words on one side and something to see or use on the other
 * (S1-E11-99; the drawings of 23 Dec 2026 share the shape). One under the other below 1024 px.
 * Who shows it: CookViewBlock, GuideCardBlock, PlanShareBlock and ClassPointsBlock. What it calls: tintClassOf.
 */
import { useId, type ReactNode } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { tintClassOf } from '../../lib/tints';

/**
 * Renders the band.
 *
 * @param props.block - the block, for its heading, words and tint
 * @param props.underWords - what stands under the words, such as buttons that change the other
 *   side (S1-E11-97), or nothing
 * @param props.children - the other side
 * @returns the section, named by its heading
 */
export function SplitBand({
  block,
  language,
  underWords,
  children,
}: {
  block: LandingBlock;
  language: LandingLanguage;
  underWords?: ReactNode;
  children: ReactNode;
}) {
  const headingId = useId();
  const body = wordsOf(block, language, 'body');
  return (
    <section
      aria-labelledby={headingId}
      className={`grid items-center gap-8 rounded-card px-3 pt-8 pb-3 sm:p-10 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)] lg:gap-16 lg:p-16 ${tintClassOf(block.tint)}`}
    >
      <div className="flex min-w-0 flex-col gap-4 px-2 sm:px-0">
        <h2
          id={headingId}
          className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display"
        >
          {wordsOf(block, language, 'heading')}
        </h2>
        {body !== '' && <p className="m-0 type-lead text-ink">{body}</p>}
        {underWords}
      </div>
      {children}
    </section>
  );
}
