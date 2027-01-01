/**
 * DiscoverPage: Read, screen 3.1 at /discover (stories S1-E5-01 and S1-E5-12; redrawn in
 * NEWLOOK-4 to board A04 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC).
 *
 * Who shows it: the router, at /discover; the top bar's and the tab bar's "Read".
 * Layout (kit `.hm`): two columns from 1200 px, the rows on the left and a 400 px side column
 * 48 px to the right (ReadSideColumn: the Writing card, Continue reading, Writers to follow this
 * week); under 1200 px the side column follows the rows. The main column, 40 px between parts:
 * - ReadHeader ("Stories, poems, plays and essays" and the lead line
 *   with the classics count and "How ranking works", DSA art. 27; S1-E5-03), 24 px above
 * - Featured this week (S1-E5-10): the sky block with "1 of 3" and its arrows, when staff picked
 *   stories this reader may see;
 * - the rows in the order of the public setting discover_shelves (S1-E5-03, Q46: changed
 *   without a release). Board A04's order is New from writers you follow (signed in), Popular
 *   (with "Popular in" in its heading row), Classics, New and rising writers (three cards,
 *   RisingWritersCards), Cookbooks and guides (CookbookShelf, once 5 books are out, with its
 *   four genre doors; COOK-4e, board K06) and one row per genre. The other words (picked, shared, new, completed,
 *   updated, rising) still work if staff put them back;
 * - "That's every shelf", with a link to Search.
 * Every row is one line of at most 20 with "View" (CLAUDE.md rule 20), and the database leaves out
 * what this reader may not see: ratings above their age (rule 18), writers either side of a block,
 * drafts and moderated stories. Nothing is chosen from what the reader has read (no personalised
 * feed in Stage 1; S1-E5-09's legal note), except "Because you read" for a member with
 * "Suggestions from reading" on (S1-E15-06), right after the first row. Popular ranks by totals
 * only (reads, likes, comments; never downvotes), the same for everyone. The wide banner sits
 * after the first row and "Because you read" (S1-E12-01), the second after the third row
 * (lib/secondAdPlace.ts). Staff book and switch both in Sponsors › Placements.
 * What it calls: ReadHeader, FeaturedBand, ReadSideColumn, DiscoverShelf (useStoryShelf →
 * browse_stories()), PopularShelf, RisingWritersCards and BecauseYouReadShelf.
 */
import { Fragment, type MouseEvent } from 'react';
import { Link } from 'react-router';

import { EmptyState } from '@/components/ui/EmptyState';
import { Notice } from '@/components/ui/Notice';
import { PlaceholderShelf } from '@/components/ui/PlaceholderShelf';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { useSession } from '@/features/auth/hooks/useSession';
import { usePublicSettings } from '@/features/flags/hooks/usePublicSettings';
import { BecauseYouReadShelf } from '@/features/suggestions/components/BecauseYouReadShelf';
import { HintSlot } from '@/features/tips/components/HintSlot';
import { useStopHint } from '@/features/tips/hooks/useStopHint';
import { useStoryCategories } from '@/features/writing/hooks/useStoryCategories';
import { useSearchTitle } from '@/lib/useSearchTitle';
import { everyLanguage } from '@/lib/storyListQuestion';

import { type ListKind, type ListRequest } from '../api/storyLists';
import { useWithPopularIn } from '../hooks/usePopularIn';
import { useRowSizeOnRead } from '../hooks/useRowSizeOnRead';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { discoverListKinds, plainList } from '../lib/listAddresses';
import { secondAdPlace } from '../lib/secondAdPlace';
import { isTooSmallToShow } from '../lib/shelfMinimum';
import { defaultShelfOrder, isMembersOwnRow } from '../lib/shelfOrder';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { BooksOnce } from './BooksOnce';
import { CookbookShelf } from './CookbookShelf';
import { DiscoverShelf } from './DiscoverShelf';
import { FeaturedBand } from './FeaturedBand';
import { PopularShelf } from './PopularShelf';
import { ReadHeader } from './ReadHeader';
import { ReadSideColumn } from './ReadSideColumn';
import { RisingWritersCards } from './RisingWritersCards';

/**
 * Recently updated in every language: every story a reader may see. It tells whether there is
 * anything at all, and it is read once for the whole page.
 */
const everyStory: ListRequest = { ...plainList('updated'), languageCode: everyLanguage };

/**
 * Turns one word of the setting into a list, if it names one.
 *
 * @param word - from discover_shelves
 * @returns the list, or null for "categories" and unknown words
 */
function shelfKindFrom(word: string): ListKind | null {
  return discoverListKinds.find((kind) => kind === word) ?? null;
}

/**
 * Whether a word of the setting can draw anything for this reader: "categories", "writers" and
 * known lists can; the follows shelf and "Picked for you" only for someone signed in; an unknown
 * word never. Used so the ad slot follows the first shelf the reader can actually get, not an
 * empty place (a visitor's ad sat straight under the heading before).
 *
 * @param word - from discover_shelves
 * @param isSignedIn - whether someone is signed in
 * @returns true when the word may draw a shelf
 */
function shelfCanShow(word: string, isSignedIn: boolean): boolean {
  if (word === 'categories' || word === 'writers') return true;
  const kind = shelfKindFrom(word);
  if (kind === null) return false;
  return isSignedIn || !isMembersOwnRow(kind);
}

/**
 * One shelf per category, in the categories table's order (board A04: Mystery, Poetry and so on).
 *
 * @param props.firstPlace - the first genre row's place from the top of the page (S1-E20-05)
 * @returns the genre rows
 */
function GenreShelves({ firstPlace }: { firstPlace: number }) {
  const { t } = useDiscoveryTranslation();
  const { categories } = useStoryCategories();
  const stopHint = useStopHint('read_genres');
  const rowSize = useRowSizeOnRead('categories');
  /**
   * Opening a genre's list stops the tip for new members above the shelves (board A16, H1).
   *
   * @param event - a click anywhere in the genre shelves
   */
  function noteGenreOpened(event: MouseEvent<HTMLDivElement>) {
    if (event.target instanceof Element && event.target.closest('a[href*="/discover/"]') !== null) {
      stopHint();
    }
  }
  return (
    // A group the hint can point at; Read has no genre chips (Robert, 20 Nov 2026), so the hint
    // sits above the genre shelves (docs/board-fixes.md, A16).
    <div id="read-genre-shelves" className="flex flex-col gap-10" onClickCapture={noteGenreOpened}>
      <HintSlot hintKey="read_genres" controlId="read-genre-shelves" />
      {categories.map((category, index) => (
        <DiscoverShelf
          key={category.slug}
          title={t(`categories.${category.slug}`, { ns: 'writing' })}
          request={plainList('category', category.slug)}
          rowSize={rowSize}
          place={firstPlace + index}
          cardLines="writer"
        />
      ))}
    </div>
  );
}

/**
 * One shelf of the setting: a list, the writers' cards, or one shelf per category.
 *
 * @param props.word - one word of discover_shelves
 * @param props.isSignedIn - the follows shelf is only for someone signed in
 * @param props.place - the row's place from the top: a row leaves out the books of the rows above
 *   it (S1-E20-05)
 * @returns the shelf or shelves, or nothing
 */
function ShelfFromSetting({
  word,
  isSignedIn,
  place,
}: {
  word: string;
  isSignedIn: boolean;
  place: number;
}) {
  const { t } = useDiscoveryTranslation();
  const rowSize = useRowSizeOnRead(word);
  // Step 1: "categories" is one shelf per category, after Cookbooks and guides, which board K06
  // puts between Completed and the genre rows (COOK-4e; it hides itself under 5 books).
  if (word === 'categories') {
    return (
      <>
        <CookbookShelf place={place} />
        <GenreShelves firstPlace={place + 1} />
      </>
    );
  }
  // Step 2: "writers" is New and rising writers (S1-E5-11): three writer cards (board A04).
  if (word === 'writers') return <RisingWritersCards />;
  // Step 3: any other word is a list; an unknown word (a typo in the setting) shows nothing.
  const kind = shelfKindFrom(word);
  if (kind === null) return null;
  // The follows shelf and "Picked for you" (S1-E2-06) belong to someone signed in.
  if (isMembersOwnRow(kind) && !isSignedIn) return null;
  // MARKETS-2d: Popular carries its "Popular in" drop-down.
  if (kind === 'popular') return <PopularShelf place={place} />;
  return (
    <DiscoverShelf
      title={t(`lists.${kind}`)}
      request={plainList(kind)}
      rowSize={rowSize}
      // A member's own row loses no book to another row and takes none from it.
      place={isMembersOwnRow(kind) ? undefined : place}
      cardLines={kind === 'following' ? 'following' : 'writer'}
    />
  );
}

/**
 * The list one word's row shows, for an ad slot that waits for that row. The slot must ask for
 * exactly the row's own list, or it costs the page one more read (S1-E4-14: both slots did).
 *
 * @param word - one word of discover_shelves
 * @returns shelf, null while the row loads; storyCount, 0 for a row too small to show (S1-E5-24)
 */
function useRowOfWord(word: string) {
  // "categories" and "writers" aren't story lists: the page's own list of every story stands in.
  const kind = shelfKindFrom(word);
  // Popular starts on the reader's country, like its row; null while that isn't known.
  const request = useWithPopularIn(kind === null ? everyStory : plainList(kind));
  // The page's own list of every story is always 21 long.
  const rowSize = useRowSizeOnRead(word);
  const isRowsList = kind !== null && request !== null;
  const { shelf } = useStoryShelf(request ?? everyStory, isRowsList ? rowSize : undefined);
  if (request === null || shelf === null) return { shelf: null, storyCount: 0 };
  const isHidden = kind !== null && isTooSmallToShow(request, shelf.stories);
  return { shelf, storyCount: isHidden ? 0 : shelf.stories.length };
}

/**
 * The wide ad slot after the first shelf (S1-E12-01), drawn only once that shelf has loaded, so
 * the ad never sits just under the heading for a moment and then jumps down (or gets counted as
 * seen before the reader has met any stories). It reads the same cached list as the shelf, so it
 * asks the server for nothing more. Discover is about every category, so it sends no context.
 *
 * @param props.word - the first word of discover_shelves this reader can get
 * @returns the slot, or nothing while the first shelf loads
 */
function FirstShelfAd({ word }: { word: string }) {
  const { shelf } = useRowOfWord(word);
  if (shelf === null) return null;
  return <PageAdSlot pageKey="discover" position={1} />;
}

/**
 * The second wide banner, after the third row (board A04; lib/secondAdPlace.ts). It waits until
 * the two rows between the banners (the second and the third) have loaded, and shows only when
 * at least one of them has stories, so the two banners are never next to each other. An empty
 * row (Classics for a reader whose languages have none) hides itself, so the banner then follows
 * the row before it. It reads the same cached lists as the rows, so it asks for nothing new.
 *
 * @param props.wordsBetween - the words of the second and third rows of discover_shelves
 * @returns the slot, or nothing while those rows load or when both are empty
 */
function LowerRowAd({ wordsBetween }: { wordsBetween: readonly [string, string] }) {
  const second = useRowOfWord(wordsBetween[0]);
  const third = useRowOfWord(wordsBetween[1]);
  if (second.shelf === null || third.shelf === null) return null;
  if (second.storyCount + third.storyCount === 0) return null;
  return <PageAdSlot pageKey="discover" position={2} />;
}

/**
 * The end of the rows (kit `.endmark`): "That's every shelf", then where to find more.
 *
 * @returns the mark
 */
function EveryShelfMark() {
  const { t } = useDiscoveryTranslation();
  return (
    <div className="flex flex-col items-center gap-2 py-6 text-center">
      <p className="m-0 type-label font-semibold text-ink-heading">{t('discover.everyShelf')}</p>
      <p className="m-0 type-meta text-ink-muted">
        {t('discover.everyShelfMore')}{' '}
        <Link to="/search" className="font-semibold text-link underline underline-offset-[3px]">
          {t('discover.everyShelfLink')}
        </Link>
      </p>
    </div>
  );
}

/**
 * How far apart two rows of the setting stand: "categories" holds many rows, which all need a place
 * of their own before the next word's.
 */
const placesPerWord = 100;

/**
 * The rows in order, with the page's two wide banners among them and the end mark after them.
 *
 * @param props.words - the words of discover_shelves this reader can get, in order
 * @param props.isSignedIn - whether someone is signed in
 * @returns the rows
 */
function ShelfRows({ words, isSignedIn }: { words: string[]; isSignedIn: boolean }) {
  // Board A04: the second banner sits after the third row (lib/secondAdPlace.ts).
  const secondAd = secondAdPlace(words);
  return (
    <div className="flex flex-col gap-10">
      {words.map((word, index) => (
        <Fragment key={word}>
          <ShelfFromSetting word={word} isSignedIn={isSignedIn} place={index * placesPerWord} />
          {/* "Because you read" (S1-E15-06): a member's own row, after the first shelf. */}
          {index === 0 && <BecauseYouReadShelf />}
          {/* The wide ad slot comes after them, so the reader meets stories first (board A04). */}
          {index === 0 && <FirstShelfAd word={word} />}
          {secondAd.kind === 'afterRow' && secondAd.index === index && (
            <LowerRowAd wordsBetween={[words[index - 1] ?? word, word]} />
          )}
        </Fragment>
      ))}
      <EveryShelfMark />
    </div>
  );
}

/**
 * The rows, or the empty state when there is no story at all.
 *
 * The rows start at once and each keeps its own grey shapes while it loads. They used to wait for
 * the list of every story, one whole trip to the database, before the first row could even ask for
 * its own (S1-E4-14: about 0.8 seconds on every visit to the live site).
 *
 * @returns the rows, the waiting shapes, the empty state or the error
 */
function DiscoverShelves() {
  const { t } = useDiscoveryTranslation();
  const { userId } = useSession();
  const { wordsOf, isSettled } = usePublicSettings();
  // Every story a reader may see; the rows below follow the reader's languages (MARKETS-2c).
  const { shelf, loadFailed } = useStoryShelf(everyStory);
  if (loadFailed) return <Notice tone="error">{t('discover.loadFailed')}</Notice>;
  // The rows' order is a setting: until it is here, two rows of grey cover shapes keep the place,
  // so the rows never change places and the footer never shows first and then jumps (SPEED-2).
  if (!isSettled) {
    return (
      <div className="flex min-h-dvh flex-col gap-10">
        <PlaceholderShelf />
        <PlaceholderShelf />
      </div>
    );
  }
  if (shelf?.total === 0) {
    return (
      <EmptyState
        title={t('seeAll.empty')}
        action={<Link to="/write/new">{t('discover.writeLink')}</Link>}
      />
    );
  }
  // The order staff set (discover_shelves); a word listed twice shows once, and a word that
  // can't draw anything for this reader is left out.
  const isSignedIn = userId !== null;
  const words = [...new Set(wordsOf('discover_shelves', defaultShelfOrder))].filter((word) =>
    shelfCanShow(word, isSignedIn),
  );
  return (
    <div className="min-h-dvh">
      {/* A book that a higher row shows is left out of the lower ones (S1-E20-05). */}
      <BooksOnce>
        <ShelfRows words={words} isSignedIn={isSignedIn} />
      </BooksOnce>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns Discover
 */
export function DiscoverPage() {
  const { t } = useDiscoveryTranslation();
  // SEO-FIX-4: "Read · Stories, poems and free classics · SiteName", as the server writes it.
  const searchTitle = useSearchTitle(t('discover.title'), 'discover');
  return (
    <PageContainer className="tmc-rise pt-8 pb-16">
      <title>{searchTitle}</title>
      {/* No search field of its own (bundle G4 SHELL: the top bar and the tab bar open Search)
          and no genre chips (Robert, 20 Nov 2026: Read has no genre chip bar). */}
      <div className="grid grid-cols-1 gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex min-w-0 flex-col gap-10">
          {/* Board A04: the header sits 24 px above the featured block (kit `.hm-h`). */}
          <div className="flex flex-col gap-6">
            <ReadHeader />
            <FeaturedBand />
          </div>
          <DiscoverShelves />
        </div>
        <ReadSideColumn />
      </div>
    </PageContainer>
  );
}
