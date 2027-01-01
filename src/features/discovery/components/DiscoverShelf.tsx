/**
 * DiscoverShelf: one shelf on Discover, filled from one story list (story S1-E5-01; board 3.1).
 *
 * The shelf is the shared Shelf: one scrolling line of at most 20, then a "View more" card to the
 * list's See all page (S1-E5-09; CLAUDE.md rule 20), with Previous and Next beside "View" (no
 * fades since CALM-4). On the Read page the heading is plain, with no small label (CALM-7c), and the
 * cards carry board A04's lines (lib/readCardLines.tsx, NEWLOOK-4).
 * An empty list draws nothing, so Discover never shows an empty row; while it loads, nothing
 * either, so the page doesn't jump. A public row with fewer than five stories in any language draws
 * nothing too (S1-E5-24; lib/shelfMinimum.ts), unless it holds controls the reader needs.
 * On Read, Home and Classics a row leaves out the books that the rows above it show, and waits for those rows
 * before it draws (S1-E20-05; hooks/useBooksOnce.ts). "View more" and its number count every book.
 * Who uses it: DiscoverPage, PopularShelf and the website's HomeShelves. What it calls:
 * useStoryShelf → browse_stories() and readCardLines.
 */
import type { ReactNode } from 'react';

import { designsForRow, resolveCoverChoice } from '@/components/covers/automaticCover';
import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';
import { MAXIMUM_SHELF_ITEMS, Shelf } from '@/components/ui/Shelf';
import type { ShelfToolbarPlacement } from '@/components/ui/ShelfToolbar';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { useShuffledOnce } from '@/lib/shuffle';
import { everyLanguage } from '@/lib/storyListQuestion';

import { type ListRequest, type ListedStory, type StoryListPage } from '../api/storyLists';
import { useBooksAbove, useRowAnswer } from '../hooks/useBooksOnce';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { withoutShown, type RowAnswer } from '../lib/booksOnce';
import { listAddress } from '../lib/listAddresses';
import { oneOfAKind } from '../lib/oneOfAKind';
import { readCardLines, type ReadCardLines } from '../lib/readCardLines';
import { isTooSmallToShow } from '../lib/shelfMinimum';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ListedStoryCard } from './ListedStoryCard';

/** What a shelf needs. */
export interface DiscoverShelfProps {
  title: string;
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
  /** How many stories to ask for; left out, one more than a row shows (S1-E20-05). */
  rowSize?: number;
  /**
   * The row's place from the top of the page, where a book shows once (S1-E20-05); left out for a
   * row that loses no book to the others, such as a member's own.
   */
  place?: number;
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
 * Whether a loaded shelf stays off the page: its list is empty and it has no note to say so, or it is
 * a public row with fewer than five stories in any language (S1-E5-24). Genre chips keep their row,
 * so the reader can pick another genre.
 *
 * @param props - what the shelf was asked to show
 * @param stories - the loaded stories
 * @returns true when nothing is drawn
 */
function staysHidden(props: DiscoverShelfProps, stories: readonly ListedStory[]): boolean {
  if (stories.length === 0) return props.emptyNote === undefined;
  // A row whose place was kept from the start stays, or the rows under it would jump (S1-E4-12).
  if (props.holdsSpace === true) return false;
  return props.toolbar === undefined && isTooSmallToShow(props.request, stories);
}

/**
 * The books a row shows: its order, without the repeats, and without the books of higher rows.
 *
 * @param props - what the shelf was asked to show
 * @param ordered - the row's books in the order of this page load
 * @param shownAbove - the books the rows above show
 * @returns at most the 20 a row draws; none when the row stays hidden
 */
function booksOfRow(
  props: DiscoverShelfProps,
  ordered: readonly ListedStory[],
  shownAbove: ReadonlySet<string>,
): ListedStory[] {
  // Step 1: a row that is too small by itself hides, whatever the other rows show.
  if (staysHidden(props, ordered)) return [];
  // Step 2: the books that no higher row shows, with at most one Bible and one anthem.
  const left = withoutShown(ordered, shownAbove);
  return (props.isVaried === true ? oneOfAKind(left) : left).slice(0, MAXIMUM_SHELF_ITEMS);
}

/**
 * The shelf once its stories are here.
 *
 * @param props.shelf - the first page of the list
 * @param props.stories - the books the row shows (booksOfRow)
 * @param props.shelfProps - what the shelf was asked to show
 * @returns the section, or nothing for an empty row without a note
 */
function LoadedShelf({
  shelf,
  stories,
  shelfProps,
}: {
  shelf: StoryListPage;
  stories: ListedStory[];
  shelfProps: DiscoverShelfProps;
}) {
  const { t, i18n } = useDiscoveryTranslation();
  const { request, cardLines, coversPerRow, emptyNote } = shelfProps;
  const { title, toolbar, toolbarPlacement, anchorId, headerAction } = shelfProps;
  const frame = { title, toolbar, toolbarPlacement, anchorId, headerAction };
  // The See all page opens in the address's language (S1-E5-35: a crawler follows the same link).
  const inPageLanguage = useWebsiteLink();
  // Step 1: an empty list with a note keeps its heading and its controls.
  if (stories.length === 0) {
    return emptyNote === undefined ? null : <Shelf {...frame} items={[]} emptyNote={emptyNote} />;
  }
  // Step 2: the stories, with board A04's lines where the row asks for them. A filled row counts
  // every language, so its page opens on every language too.
  const isFilledUp = shelf.isFilledUp === true;
  return (
    <Shelf
      {...frame}
      seeAllHref={inPageLanguage(
        listAddress(isFilledUp ? { ...request, languageCode: everyLanguage } : request),
      )}
      totalCount={shelf.total}
      {...(coversPerRow === undefined ? {} : { coversPerRow })}
      items={storyItems(stories, cardLines, t, i18n.language)}
    />
  );
}

/**
 * What the row tells the rows under it (lib/booksOnce.ts).
 *
 * @param isHere - true once the row's own books are here
 * @param loadFailed - true when they can't come
 * @param stories - the books the row shows, or null while it waits
 * @returns the answer
 */
function answerOf(isHere: boolean, loadFailed: boolean, stories: ListedStory[] | null): RowAnswer {
  if (stories !== null) return stories.map((story) => story.id);
  if (isHere) return 'waiting';
  return loadFailed ? [] : 'loading';
}

/**
 * Renders the shelf, grey cover shapes while it loads (after 300 ms; design books item 15), or
 * nothing when it stays hidden.
 *
 * @param props - see DiscoverShelfProps
 * @returns the shelf section or null
 */
export function DiscoverShelf(props: DiscoverShelfProps) {
  const { shelf, loadFailed } = useStoryShelf(props.request, props.rowSize);
  const above = useBooksAbove(props.place);
  // Step 1: the row's order: this page load's shuffle, or the list's own (see isShuffled). A row
  // filled up with other languages keeps its order: the reader's own languages stay in front.
  const isShuffled = props.isShuffled === true && shelf?.isFilledUp !== true;
  const ordered = useShuffledOnce(shelf?.stories, isShuffled);
  // Step 2: its books, once the rows above have said what they show.
  const isReady = shelf !== null && !above.isWaiting;
  const stories = isReady ? booksOfRow(props, ordered, above.shownIds) : null;
  useRowAnswer(props.place, answerOf(shelf !== null, loadFailed, stories));
  if (shelf !== null && stories !== null) {
    return <LoadedShelf shelf={shelf} stories={stories} shelfProps={props} />;
  }
  // Step 3: until then grey shapes. A row whose books are here keeps its place from the first
  // moment, unless it is going to stay hidden.
  const keepsPlace = shelf !== null && !staysHidden(props, ordered);
  return (
    <PlaceholderShelf
      title={props.title}
      toolbar={props.toolbar}
      toolbarPlacement={props.toolbarPlacement}
      holdsSpace={props.holdsSpace === true || keepsPlace}
    />
  );
}
