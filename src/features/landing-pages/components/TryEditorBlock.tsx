/**
 * TryEditorBlock: "Try the editor" on a landing page (bundle LANDING-CTA; board A10d, kit
 * `.trybox`): an Isabelline box with the kicker, the heading and a line of words on the left, and
 * on the right the small editor a visitor can type in before joining (LandingWriteSketch, the
 * same one the home page uses). Nothing typed is saved or sent anywhere; the one action is the
 * join link, whose words staff write (button_label).
 * The block's words come from the CMS (CLAUDE.md rule 4); the editor's own labels are interface
 * text in the website namespace.
 * Who shows it: LandingBlockView. What it calls: LandingWriteSketch and wordsOf.
 */
import { SplitHeadingWords } from '@/components/ui/SplitHeadingWords';
import { LandingWriteSketch } from '@/features/website/components/landing/LandingWriteSketch';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';

/** What the block needs. */
interface TryEditorBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/**
 * Renders the block.
 *
 * @returns the section
 */
export function TryEditorBlock({ block, language }: TryEditorBlockProps) {
  const kicker = wordsOf(block, language, 'kicker');
  const body = wordsOf(block, language, 'body');
  return (
    <section className="box-surface grid items-start gap-8 rounded-card border p-6 lg:grid-cols-[5fr_7fr] lg:p-12">
      {/* Step 1: what the block offers, in the CMS's words. */}
      <div className="flex min-w-0 flex-col gap-3">
        {kicker !== '' && <p className="eyebrow m-0">{kicker}</p>}
        {/* A heading beside the editor: at most three words a line (SPLIT-HEADINGS). */}
        <h2 className="m-0 type-h2 text-ink-heading wrap-anywhere">
          <SplitHeadingWords heading={wordsOf(block, language, 'heading')} />
        </h2>
        {body !== '' && <p className="m-0 type-long text-ink">{body}</p>}
      </div>
      {/* Step 2: the editor itself, working, with nothing saved. */}
      <LandingWriteSketch button={wordsOf(block, language, 'button_label')} />
    </section>
  );
}
