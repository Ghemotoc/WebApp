/**
 * DiscoverShelf: one shelf on Discover, filled from one story list (story S1-E5-01; board 3.1).
 *
 * The shelf is the shared Shelf: one scrolling line of at most 20, then a "View more" card to the
 * list's See all page (S1-E5-09; CLAUDE.md rule 20), with Previous and Next beside "View" (no
 * fades since CALM-4). On the Read page the heading is plain, with no eyebrow (CALM-7c), and the
 * cards carry board A04's lines (lib/readCardLines.tsx, NEWLOOK-4).
 * An empty list draws nothing, so Discover never shows an empty row; while it loads, nothing
 * either, so the page doesn't jump.
 * Who uses it: DiscoverPage, PopularShelf and the website's HomeShelves. What it calls:
 * useStoryShelf → browse_stories() and readCardLines.
 */
import type { ReactNode } from 'react';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';
import { Shelf } from '@/components/ui/Shelf';
import type { ShelfToolbarPlacement } from '@/components/ui/ShelfToolbar';
import { useShuffledOnce } from '@/lib/shuffle';

import type { ListRequest, ListedStory } from '../api/storyLists';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { listAddress } from '../lib/listAddresses';
import { oneOfAKind } from '../lib/oneOfAKind';
import { readCardLines, type ReadCardLines } from '../lib/readCardLines';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ListedStoryCard } from './ListedStoryCard';

/** What a shelf needs. */
export interface DiscoverShelfProps {
  title: string;
  /** The small label above the heading; the Read page's rows have none since CALM-7c. */
  eyebrow?: string;
  request: ListRequest;
  /**
   * The Read page's card lines (board A04, NEWLOOK-4): the writer alone, plus the follows row's
   * "**New chapter 22** · 5 hours ago" or Popular's "18k reads", and no pills. Left out, the
   * cards keep their usual "writer · 15 chapters" line and pills (the website's home page, a
   * genre page's row).
   */
  cardLines?: ReadCardLines;
  /** Controls between the heading and the row (the home page's genre chips, LOOK-3). */
  toolbar?: ReactNode;
  /**
   * Where the toolbar sits: above the row (the default) or under it, as the Home page's genre
   * chips do on board A01 (Robert's review of 25 Nov 2026).
   */
  toolbarPlacement?: ShelfToolbarPlacement;
  /** The section's id, for links from elsewhere on the page. */
  anchorId?: string;
  /**
   * A control at the top right of the heading row, before "View 54" (board A04: Popular's
   * "Popular in" drop-down, NEWLOOK-4).
   */
  headerAction?: ReactNode;
  /**
   * What the row says when the list is empty. Without it an empty shelf isn't drawn; with it the
   * shelf stays, so its controls stay where the reader left them (LOOK-3).
   */
  emptyNote?: string;
  /**
   * True shows the row's stories in a new random order on every page load (the home page's
   * Completed row; Robert's decision card, 12 Dec 2026). Left out, the list's own order stays,
   * so Trending keeps its ranking.
   */
  isShuffled?: boolean;
  /** True keeps at most one Bible and one anthem in the row (S1-E11-85; lib/oneOfAKind.ts). */
  isVaried?: boolean;
  /** Six covers in view from 1200 px instead of five (the Classics page, board A18). */
  coversPerRow?: 5 | 6;
  /** True keeps the row's place from the first moment, so the rows under it don't move. */
  holdsSpace?: boolean;
}

/**
 * The row's cards, with the cover designs spread along the row and, on the Read page, board
 * A04's lines and no pills.
 *
 * @param stories - the stories of the row
 * @param cardLines - the Read page's lines, or undefined for the usual card
 * @param t - the discovery namespace's translate function
 * @param language - the interface language
 * @returns the shelf's items
 */
function storyItems(
  stories: ListedStory[],
  cardLines: ReadCardLines | undefined,
  t: ReturnType<typeof useDiscoveryTranslation>['t'],
  language: string,
) {
  const covers = designsForRow(stories);
  return stories.map((story, index) => ({
    key: story.slug,
    content: (
      <ListedStoryCard
        story={story}
        cover={covers[index] ?? resolveCoverChoice(story)}
        pillSet={cardLines === undefined ? 'every' : 'none'}
        {...(cardLines === undefined ? {} : readCardLines(story, cardLines, t, language))}
      />
    ),
  }));
}

/**
 * Renders the shelf, grey cover shapes while it loads (after 300 ms; design books item 15), or
 * nothing when the list is empty.
 *
 * @returns the shelf section or null
 */
export function DiscoverShelf({
  title,
  eyebrow,
  request,
  toolbar,
  toolbarPlacement,
  anchorId,
  emptyNote,
  cardLines,
  headerAction,
  coversPerRow,
  isShuffled = false,
  isVaried = false,
  holdsSpace = false,
}: DiscoverShelfProps) {
  const { t, i18n } = useDiscoveryTranslation();
  const { shelf } = useStoryShelf(request);
  // The row's order: this page load's shuffle, or the list's own order (see isShuffled).
  const stories = useShuffledOnce(shelf?.stories, isShuffled);
  // Step 1: while the first page loads, the heading and grey cover shapes after 300 ms.
  if (shelf === null) {
    return (
      <PlaceholderShelf
        eyebrow={eyebrow}
        title={title}
        toolbar={toolbar}
        toolbarPlacement={toolbarPlacement}
        holdsSpace={holdsSpace}
      />
    );
  }
  // Step 2: an empty list hides the shelf, unless it has a note to show instead.
  if (shelf.stories.length === 0) {
    if (emptyNote === undefined) return null;
    return (
      <Shelf
        eyebrow={eyebrow}
        title={title}
        toolbar={toolbar}
        toolbarPlacement={toolbarPlacement}
        anchorId={anchorId}
        headerAction={headerAction}
        items={[
          { key: 'empty', content: <p className="m-0 type-body text-ink-muted">{emptyNote}</p> },
        ]}
      />
    );
  }
  // Step 3: the stories, with board A04's lines where the row asks for them.
  return (
    <Shelf
      eyebrow={eyebrow}
      title={title}
      seeAllHref={listAddress(request)}
      totalCount={shelf.total}
      toolbar={toolbar}
      toolbarPlacement={toolbarPlacement}
      anchorId={anchorId}
      headerAction={headerAction}
      {...(coversPerRow === undefined ? {} : { coversPerRow })}
      items={storyItems(isVaried ? oneOfAKind(stories) : stories, cardLines, t, i18n.language)}
    />
  );
}
