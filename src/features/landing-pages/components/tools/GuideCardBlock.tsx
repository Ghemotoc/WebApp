/**
 * GuideCardBlock: a how-to guide's opening on a card: its name, then what it needs, one part under
 * the other (S1-E11-99; Anna's drawing of 23 Dec 2026).
 * Who shows it: ToolBlockView. What it calls: SplitBand and parseGuideParts.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { parseGuideParts } from '../../lib/recipeSample';

import { SplitBand } from './SplitBand';

/**
 * Renders the band.
 *
 * @returns the section
 */
export function GuideCardBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <SplitBand block={block} language={language}>
      <div className="flex min-w-0 flex-col gap-4 rounded-card bg-paper p-5 sm:p-8">
        <h3 className="m-0 type-heading text-ink-heading">{wordsOf(block, language, 'title')}</h3>
        <dl className="m-0 flex flex-col divide-y divide-hairline">
          {parseGuideParts(wordsOf(block, language, 'parts')).map((part) => (
            <div key={part.name} className="py-5 first:pt-0 last:pb-0">
              <dt className="type-label font-semibold text-ink-heading">{part.name}</dt>
              <dd className="m-0 type-body text-ink">{part.words}</dd>
            </div>
          ))}
        </dl>
      </div>
    </SplitBand>
  );
}
