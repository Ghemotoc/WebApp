/**
 * TryAtlasBlock: the Story Atlas page's try box (S1-E11-97; Anna's drawing of 23 Dec 2026): the
 * planner's five parts as tabs, with a sample story. Relationships is open first. The open part
 * stays while the tab is open, also when the language changes; nothing is stored or sent.
 *
 * The parts and the planner's texts load with this block, so other product pages don't carry them;
 * a box of about the same height holds the place until then and while a shorter part is open.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: PlanTabs, TryAtlasPanel (lazy),
 * parseAtlasAreas and useTriedValue.
 */
import { lazy, Suspense, useId } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { useTriedValue } from '../../hooks/useTriedValue';
import { parseAtlasAreas } from '../../lib/atlasSample';
import { wordsOf } from '../../lib/blocks';

import { PlanTabs } from './plan/PlanTabs';

/** The open part, in a chunk of its own with the planner's texts. */
const TryAtlasPanel = lazy(() => import('./plan/TryAtlasPanel'));

/** The part open first: Relationships, the one that shows the most at a glance. */
const FIRST_OPEN = '1';

/**
 * Renders the box.
 *
 * @returns the section, named by the block's heading (read out, not drawn: the tabs say the rest)
 */
export function TryAtlasBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  const idPrefix = useId();
  const [chosen, setChosen] = useTriedValue(`${block.id}-open`, FIRST_OPEN);
  const open = Number(chosen);
  const areas = parseAtlasAreas(wordsOf(block, language, 'areas'));
  const heading = wordsOf(block, language, 'heading');
  return (
    <section
      aria-labelledby={`${idPrefix}-heading`}
      className="grid min-h-[720px] min-w-0 content-start gap-4 rounded-card bg-paper p-2 sm:p-4 lg:min-h-[580px] lg:grid-cols-[200px_minmax(0,1fr)] lg:gap-6"
    >
      <h2 id={`${idPrefix}-heading`} className="sr-only">
        {heading}
      </h2>
      <PlanTabs
        label={heading}
        idPrefix={idPrefix}
        areas={areas}
        open={open}
        onOpen={(place) => setChosen(String(place))}
      />
      <div
        role="tabpanel"
        id={`${idPrefix}-panel`}
        aria-labelledby={`${idPrefix}-tab-${chosen}`}
        tabIndex={0}
        className="flex min-w-0 flex-col gap-4 rounded-field p-1"
      >
        <h3 className="m-0 type-h2 text-ink-heading">{areas[open]?.name}</h3>
        <Suspense fallback={null}>
          <TryAtlasPanel block={block} language={language} open={open} />
        </Suspense>
      </div>
    </section>
  );
}
