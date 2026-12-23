/**
 * SignatureBlocks: picks the drawing for each landing page's signature section (bundle
 * LANDING-FIX-1b; doc tab "Layout: one look per page", approved by Robert, 14 Dec 2026): one
 * paragraph three ways (Write), the story shelves (Read), the noticeboard (Together), and a term
 * timeline with a facts table (Classes).
 * Who shows it: LandingBlockView, for the kinds isSignatureKind() names. What it calls:
 * ThreeWaysBlock, NoticeboardBlock, TimelineBlock, FactsTableBlock and the home page's Trending
 * and Completed shelves.
 */
import { CompletedShelf, TrendingShelf } from '@/features/website/components/HomeShelves';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';

import { NoticeboardBlock } from './NoticeboardBlock';
import { FactsTableBlock, TimelineBlock } from './TermBlocks';
import { ThreeWaysBlock } from './ThreeWaysBlock';

/** What a signature block needs. */
interface SignatureBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
  /** True in the editor's preview, where the shelves don't read stories. */
  isPreview?: boolean;
}

/**
 * The Read page's shelves (board A10ep): the real Trending and Completed rows Discover shows, one
 * line each, with no read counts. An optional heading sits above them; each shelf names itself.
 * In the editor's preview the rows are left out, so staff editing a page don't read stories.
 *
 * @returns the section
 */
function StoryShelvesBlock({ block, language, isPreview }: SignatureBlockProps) {
  const heading = wordsOf(block, language, 'heading');
  return (
    <section className="flex min-w-0 flex-col gap-8">
      {heading !== '' && <h2 className="m-0 type-h2 text-ink-heading">{heading}</h2>}
      {isPreview !== true && (
        <>
          <TrendingShelf />
          <CompletedShelf />
        </>
      )}
    </section>
  );
}

/**
 * One row of real stories on its own, with the page's own title (S1-E11-94): the Read page puts
 * Trending and Completed apart. The rules are the shelves' own, the same as on Home.
 *
 * @returns the row; the editor's preview shows its title only
 */
function StoryRowBlock({ block, language, isPreview }: SignatureBlockProps) {
  const title = wordsOf(block, language, 'heading');
  if (isPreview === true) return <h2 className="m-0 type-h2 text-ink-heading">{title}</h2>;
  if (block.kind === 'trending_row') return <TrendingShelf title={title} />;
  return <CompletedShelf title={title} />;
}

/**
 * Renders one signature block by its kind.
 *
 * @returns the block, or null for any other kind
 */
export function SignatureBlockView(props: SignatureBlockProps) {
  const { block, language } = props;
  if (block.kind === 'three_ways') return <ThreeWaysBlock block={block} language={language} />;
  if (block.kind === 'story_shelves') return <StoryShelvesBlock {...props} />;
  if (block.kind === 'trending_row' || block.kind === 'completed_row') {
    return <StoryRowBlock {...props} />;
  }
  if (block.kind === 'noticeboard') return <NoticeboardBlock block={block} language={language} />;
  if (block.kind === 'timeline') return <TimelineBlock block={block} language={language} />;
  if (block.kind === 'facts_table') return <FactsTableBlock block={block} language={language} />;
  return null;
}
