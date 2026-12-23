/**
 * TrySpaceBlock: the Book clubs page's try box (S1-E11-98; the drawing of 23 Dec 2026): a visitor
 * names a space, picks its banner color and how people join, and the space beside the choices
 * follows. Nothing is stored or sent.
 * The spaces' own parts and texts load with this block, so other product pages don't carry them; a
 * box of about the same height holds the place until then.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: TrySpaceSample (lazy).
 */
import { lazy, Suspense } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { planLines } from '../../lib/planBlocks';
import { parseSampleThreads } from '../../lib/spaceLines';

/** The working space, in a chunk of its own with the spaces' texts. */
const TrySpaceSample = lazy(() => import('./TrySpaceSample'));

/**
 * Renders the box.
 *
 * @returns the space, or an empty box of about the same height while it loads
 */
export function TrySpaceBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <Suspense
      fallback={<div className="min-h-[1200px] rounded-card bg-paper lg:min-h-[640px]"></div>}
    >
      <TrySpaceSample
        sampleKey={block.id}
        exampleName={wordsOf(block, language, 'heading')}
        ownerName={wordsOf(block, language, 'owner_name')}
        description={wordsOf(block, language, 'body')}
        threads={parseSampleThreads(wordsOf(block, language, 'thread_lines'))}
        rules={planLines(wordsOf(block, language, 'space_rules'))}
      />
    </Suspense>
  );
}
