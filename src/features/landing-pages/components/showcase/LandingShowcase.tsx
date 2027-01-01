/**
 * LandingShowcase: the product picture beside a landing page's title (bundle LANDING-CTA; boards
 * A10d to A10g of the website new look, kit `.pshot`). Robert, 12 Dec 2026: each page shows the
 * product, so a visitor sees how it works before joining.
 *
 * The picture is a faithful drawing of our own screen in real HTML (never a screenshot that goes
 * stale): a small browser bar with the site's address, then the editor, the reader at night, a
 * forum thread or a class space. Its words come from the hero's showcase_* fields in the CMS
 * (CLAUDE.md rule 4); only the toolbar's fixed words ("Publish", "Aa") are interface text. The
 * whole drawing is one picture for screen readers (role="img"), named by the description staff
 * write (showcase_alt, WCAG 2.2, 1.1.1), so nothing inside it can be focused or read twice.
 * Who shows it: LandingHero. What it calls: showcaseWordsOf and the four drawings.
 */
import { brand } from '@/config/brand';
import type { LandingBlock, LandingLanguage, LandingShowcaseKind } from '@/schemas/landingPages';

import { wordsOf } from '../../lib/blocks';
import { showcaseWordsOf } from '../../lib/showcaseLines';

import { ShowcaseClassSpace } from './ShowcaseClassSpace';
import { ShowcaseEditor } from './ShowcaseEditor';
import { ShowcaseForum } from './ShowcaseForum';
import { ShowcaseReader } from './ShowcaseReader';

/** The kinds this file draws. The others are hero looks of their own, with no browser bar. */
type DrawnShowcaseKind = Exclude<
  LandingShowcaseKind,
  'cover_wall' | 'tool' | 'who_can_read' | 'words_card' | 'fluff'
>;

/** The address each drawing shows in its browser bar, after the site's domain. */
const addressPaths: Record<DrawnShowcaseKind, string> = {
  editor: '/write',
  reader: '/read',
  forum: '/forums',
  class_space: '/classes',
};

/**
 * Says whether a hero's kind is one of the drawings in this file.
 *
 * @param kind - the kind staff picked, or undefined
 * @returns true for the editor, the reader, a forum thread and a class space
 */
function isDrawnKind(kind: LandingShowcaseKind | undefined): kind is DrawnShowcaseKind {
  return kind !== undefined && kind in addressPaths;
}

/** What the picture needs. */
interface LandingShowcaseProps {
  hero: LandingBlock;
  language: LandingLanguage;
}

/**
 * The browser bar above the drawing: three dots and the address, as the kit's `.pbar` draws it.
 *
 * @param props.path - the address after the domain
 * @returns the bar
 */
function BrowserBar({ path }: { path: string }) {
  return (
    <div className="flex h-9 items-center gap-2 border-b border-hairline px-4">
      {/* Three dots: decoration only, like the rest of the drawing. */}
      <span className="size-2 rounded-full bg-control-border" />
      <span className="size-2 rounded-full bg-control-border" />
      <span className="size-2 rounded-full bg-control-border" />
      <span className="ml-2 min-w-0 truncate type-meta text-ink-muted">
        {brand.siteDomain}
        {path}
      </span>
    </div>
  );
}

/**
 * Renders the picture, or nothing when the hero has none.
 *
 * @returns the drawing in its frame, or null
 */
export function LandingShowcase({ hero, language }: LandingShowcaseProps) {
  const kind = hero.showcase;
  // The About us cover wall (ABOUT-3) is a hero look of its own, CoverWallHero, not a drawing.
  // Neither is a product page's try box (S1-E11-92), which is a block of the page (ToolHero).
  // Nor is the card with a writer's choice (S1-E20-22), which has no browser bar (WhoCanReadCard).
  // Nor is a card of words (S1-E20-14), which is read as text (WordsCardHero).
  if (!isDrawnKind(kind)) return null;
  // Step 1: the words inside the picture and its description, in the visitor's language.
  const words = showcaseWordsOf(hero, language);
  const description = wordsOf(hero, language, 'showcase_alt');
  // Step 2: one picture for screen readers, with the drawing for the kind staff picked.
  return (
    <div
      role="img"
      aria-label={description}
      data-showcase={kind}
      className="flex min-w-0 flex-col overflow-hidden rounded-card border border-hairline bg-surface"
    >
      <BrowserBar path={addressPaths[kind]} />
      {kind === 'editor' && <ShowcaseEditor words={words} />}
      {kind === 'reader' && <ShowcaseReader words={words} />}
      {kind === 'forum' && <ShowcaseForum words={words} />}
      {kind === 'class_space' && <ShowcaseClassSpace words={words} />}
    </div>
  );
}
