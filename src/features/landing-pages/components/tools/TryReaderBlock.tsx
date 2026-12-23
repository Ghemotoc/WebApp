/**
 * TryReaderBlock: the Read page's try box (S1-E11-94; Anna's drawing of 23 Dec 2026): a passage on
 * the reader's own paper, with its typefaces and text sizes, and a bookmark that moves to the line
 * a visitor presses. Nothing is stored or sent, and a member's own reading settings stay as they are.
 * The reader's parts and their texts load with this block, so other product pages don't carry them;
 * a box of about the same height holds the place until then.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: TryReaderSample (lazy).
 */
import { lazy, Suspense } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { planLines } from '../../lib/planBlocks';

/** The working passage, in a chunk of its own with the reader's settings texts. */
const TryReaderSample = lazy(() => import('./TryReaderSample'));

/**
 * Renders the box.
 *
 * @returns the passage, or an empty box of the same height while it loads
 */
export function TryReaderBlock({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <Suspense
      fallback={<div className="min-h-[740px] rounded-card bg-paper lg:min-h-[540px]"></div>}
    >
      <TryReaderSample
        sampleKey={block.id}
        title={wordsOf(block, language, 'heading')}
        lines={planLines(wordsOf(block, language, 'passage_lines'))}
        hint={wordsOf(block, language, 'note')}
        linkLabel={wordsOf(block, language, 'link_label')}
        chapterPath={wordsOf(block, language, 'chapter_path')}
      />
    </Suspense>
  );
}
