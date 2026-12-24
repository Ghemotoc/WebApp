/**
 * CookViewBlock: the cook view on a card (S1-E11-99; Anna's drawing of 23 Dec 2026): one step of a
 * sample recipe at a time, with its timer. The step is the cook view's own (CookStepPanel).
 * The recipe parts and their texts load with this block, so other product pages don't carry them.
 * Who shows it: ToolBlockView. What it calls: SplitBand and CookViewSample (lazy).
 */
import { lazy, Suspense } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';

import { SplitBand } from './SplitBand';

/** The working step, in a chunk of its own with the recipe texts. */
const CookViewSample = lazy(() => import('./CookViewSample'));

/**
 * Renders the band.
 *
 * @returns the section
 */
export function CookViewBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <SplitBand block={block} language={language}>
      <div className="flex min-h-[340px] min-w-0 flex-col items-center justify-between gap-6 rounded-card bg-paper p-5 text-center sm:p-8">
        <Suspense fallback={null}>
          <CookViewSample sampleKey={block.id} steps={wordsOf(block, language, 'recipe_steps')} />
        </Suspense>
      </div>
    </SplitBand>
  );
}
