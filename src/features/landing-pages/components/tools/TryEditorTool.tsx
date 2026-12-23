/**
 * TryEditorTool: the Write page's try box (S1-E11-93; Anna's drawing of 23 Dec 2026): the small
 * editor of the home page across the whole hero band. Its button is the quiet one, because the
 * band already holds the page's main button.
 *
 * Nothing is saved or sent while a visitor types; the button keeps the text on the way to Sign up,
 * as on the home page.
 * Who shows it: ToolHero, through ToolBlockView. What it calls: LandingWriteSketch.
 */
import { LandingWriteSketch } from '@/features/website/components/landing/LandingWriteSketch';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';

/**
 * Renders the box.
 *
 * @returns the section, named by the block's heading
 */
export function TryEditorTool({
  block,
  language,
}: {
  block: LandingBlock;
  language: LandingLanguage;
}) {
  return (
    <section aria-label={wordsOf(block, language, 'heading')} className="min-w-0">
      <LandingWriteSketch button={wordsOf(block, language, 'button_label')} isWide />
    </section>
  );
}
