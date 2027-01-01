/**
 * Shelf: one sideways row of covers (story S1-E1-03; redrawn in bundle CALM-4).
 *
 * The rules (CLAUDE.md rule 20; the simplified design, Robert, 20 Nov 2026, 10:18 UTC;
 * design/simplified-system/components/Shelf/README.md):
 *   - One row, never a grid: at most 20 covers, then a View more card to the See all page.
 *   - Whole covers only: 5 in view from 1024 px, 4 from 600 px, and on phones 2 and the edge of a
 *     third. Each cover takes its width from the row (a fifth of the column less the gaps); gaps
 *     are 24 px, 16 px on phones.
 *   - No fade at the edges and no scroll bar (the fade was visual overload). The row snaps to a
 *     cover, scrolls smoothly only without reduced motion and never turns by itself.
 *   - Previous and Next sit at the top right beside "View 54", from 600 px; each press moves one
 *     screenful (useShelfScroll). Phones swipe.
 *   - The row is a list: each cover is one link in a list item. The row itself is a labelled,
 *     focusable region, so a keyboard can scroll it with the arrow keys.
 *   - In the interface these are rows with plain headings ("Trending"), never "shelves", so
 *     "bookshelf" means one thing (Bookshelf, the collections members make).
 * Who uses it: Discover, Classics, Library, profiles, search, the website home page and /design.
 */
import { useId, useRef, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { cn } from '@/lib/utils';

import { ShelfArrows } from './ShelfArrows';
import { ShelfRow } from './ShelfRow';
import { useShelfScroll } from './useShelfScroll';
import { ViewMoreCard } from './ViewMoreCard';
import { ShelfToolbar, type ShelfToolbarPlacement } from './ShelfToolbar';

/** A row never shows more than this many items (CLAUDE.md rule 20). */
export const MAXIMUM_SHELF_ITEMS = 20;

/** One item in the row: a stable key and what to draw (usually a StoryCard). */
export interface ShelfItem {
  key: string;
  content: ReactNode;
}

/** What a Shelf needs. */
export interface ShelfProps {
  title: string;
  items: ShelfItem[];
  /** The See all page for this row (S1-E5-09); left out for a row that never holds more than 20. */
  seeAllHref?: string;
  /** How many the whole list holds, when the caller has only its first page; defaults to the items. */
  totalCount?: number;
  /** Controls between the heading and the row, such as the home page's genre chips (LOOK-3). */
  toolbar?: ReactNode;
  /**
   * Where the toolbar sits: above the row (the default) or under it, as the Home page's genre
   * chips do on board A01 (Robert's review of 25 Nov 2026).
   */
  toolbarPlacement?: ShelfToolbarPlacement;
  /** The section's id, for links to it from elsewhere on the page ("#trending"). */
  anchorId?: string;
  /**
   * A link at the top right, before the arrows, such as the Home page's "Open library" (CALM-7c,
   * board New-Home). The caller draws it (a text button).
   */
  headerAction?: ReactNode;
  /**
   * How many covers fill the row on wide screens: 5 (every row) or 6 from 1200 px (board A18,
   * the Classics page's shelves, NEWLOOK-4e).
   */
  coversPerRow?: 5 | 6;
  /**
   * What an empty row says instead of covers, across the whole width (S1-E3-19: inside the row it
   * was squeezed into one cover's column).
   */
  emptyNote?: string;
  /**
   * True for a row that stands under a heading of its own group, such as "Earlier prompts": its
   * title is then one level and one size smaller (S1-E20-02).
   */
  isInGroup?: boolean;
}

/** The "View 54" link beside the arrows; its full name says which row it opens. */
function SeeAllLink({ href, count, title }: { href: string; count: number; title: string }) {
  const { t, i18n } = useTranslation();
  // "View 22,500" in English, "22.500 ansehen" in German: each language writes its own sign.
  const writtenCount = new Intl.NumberFormat(i18n.language).format(count);
  return (
    <a
      href={href}
      className="inline-flex min-h-9 items-center whitespace-nowrap type-label font-semibold text-link underline underline-offset-[3px]"
    >
      {t('shelf.viewCount', { count: writtenCount })}{' '}
      <span className="sr-only">{t('shelf.inRow', { title })}</span>
    </a>
  );
}

/** What the line above the covers needs. */
interface ShelfHeaderProps {
  headingId: string;
  title: string;
  headerAction: ReactNode;
  isInGroup: boolean;
  /** The View link and the arrows. */
  children: ReactNode;
}

/**
 * The line above the covers: the heading on the left, the row's controls on the right.
 *
 * NEWLOOK-4 (boards A01 and A04, kit `.sh`): the heading in Literata 28/34, then View N
 * (underlined) and the arrows 16 px apart, 16 px above the covers. A control in the row goes
 * under a heading that leaves it no room, never over it (S1-E18-22: "Populært" and its drop-down
 * crossed on a phone). The control and View also wrap when a long country name leaves no room for
 * both on a narrow phone, and View goes under a heading whose longest word leaves it no room
 * ("Gemeinfreie Klassiker"; S1-E18-38).
 *
 * @returns the heading and the controls
 */
function ShelfHeader({ headingId, title, headerAction, isInGroup, children }: ShelfHeaderProps) {
  const Heading = isInGroup ? 'h3' : 'h2';
  return (
    <div className="mb-4 flex flex-wrap items-center justify-between gap-4">
      {/* Without a control the heading starts from its longest word: View stays beside a heading of
          two lines and goes under it only when that word leaves no room. */}
      <div className={cn('min-w-0', headerAction === undefined && 'grow basis-[min-content]')}>
        <Heading id={headingId} className={cn('m-0', isInGroup ? 'type-heading' : 'type-h2')}>
          {title}
        </Heading>
      </div>
      <div
        className={cn(
          'flex items-center gap-4',
          headerAction === undefined ? 'flex-none' : 'max-w-full min-w-0 flex-wrap',
        )}
      >
        {headerAction}
        {children}
      </div>
    </div>
  );
}

/**
 * Renders the heading, View and the arrows, then the row.
 *
 * @returns the row's section
 */
export function Shelf({
  title,
  items,
  seeAllHref,
  totalCount,
  toolbar,
  toolbarPlacement = 'above',
  anchorId,
  headerAction,
  coversPerRow = 5,
  emptyNote,
  isInGroup = false,
}: ShelfProps) {
  const headingId = useId();
  const rowRef = useRef<HTMLDivElement>(null);
  const { state, scrollByPage } = useShelfScroll(rowRef);

  // Show the first 20; the rest are reached through the View more card and the View link.
  const visibleItems = items.slice(0, MAXIMUM_SHELF_ITEMS);
  const listSize = totalCount ?? items.length;
  // A short list has more too when the page left some of it out (S1-E20-05: a book shows once).
  const hasMore = listSize > visibleItems.length && seeAllHref !== undefined;

  return (
    <section id={anchorId} aria-labelledby={headingId} className="scroll-mt-6">
      <ShelfHeader
        headingId={headingId}
        title={title}
        headerAction={headerAction}
        isInGroup={isInGroup}
      >
        {hasMore && <SeeAllLink href={seeAllHref} count={listSize} title={title} />}
        {state.overflows && (
          <ShelfArrows
            rowTitle={title}
            isBackDisabled={state.atStart}
            isForwardDisabled={state.atEnd}
            onScroll={scrollByPage}
          />
        )}
      </ShelfHeader>
      <ShelfToolbar toolbar={toolbar} placement={toolbarPlacement} spot="above" />
      <ShelfRow
        rowRef={rowRef}
        title={title}
        items={visibleItems}
        coversPerRow={coversPerRow}
        emptyNote={emptyNote}
        viewMore={
          hasMore ? (
            <ViewMoreCard href={seeAllHref} shelfTitle={title} totalCount={listSize} />
          ) : undefined
        }
      />
      <ShelfToolbar toolbar={toolbar} placement={toolbarPlacement} spot="below" />
    </section>
  );
}
