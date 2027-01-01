/**
 * HomeShelves: the two rows of stories on the landing page (story S1-E5-08; NEWLOOK-3b, board
 * A02) and on a member's Home (NEWLOOK-3a, board A01): "Trending" and "Completed
 * stories". The landing places them apart, Trending after "Everything a story needs" and
 * Completed after "Start in 3 steps" (Robert, 4 Dec 2026, 12:52 UTC), so each row is exported on
 * its own. Since the new look the rows have no eyebrow (Robert: "not every section needs an
 * eyebrow"). Trending's genre chips stay on a member's Home, where board A01 draws them under the
 * row; the landing draws none.
 *
 * The rows are the shared Discover shelves, which already keep to ratings, blocks and removed
 * content (S1-E5-01) and end with "View more" (S1-E5-09, CLAUDE.md rule 20). The chips are one
 * radio group: "Every genre" or one category (the copy rule allows no "All"); the row keeps its
 * stories while the next ones load, so the chips never move. Titles are interface text.
 * Trending stands above Completed: inside a BooksOnce (both home pages) Completed leaves out the books
 * Trending shows (S1-E20-05).
 * Who shows it: WebsiteHomePage, MemberHomePage and the landing pages' story rows (SignatureBlocks). What it calls: DiscoverShelf, ChoiceChips.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { ChoiceChips } from '@/components/ui/ChoiceChips';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { DiscoverShelf } from '@/features/discovery/components/DiscoverShelf';
import { longShelfRows } from '@/lib/storyListQuestion';
import { useStoryCategories } from '@/features/writing/hooks/useStoryCategories';

/** Trending's place among the rows that don't repeat a book; Completed comes next. */
const trendingPlace = 0;

/** The value of the "Every genre" chip. */
const allGenres = '';

/**
 * A shelf's list, with at most a category.
 *
 * @param kind - the list
 * @param categorySlug - one category, or null for all
 * @returns the request
 */
function shelfRequest(kind: ListRequest['kind'], categorySlug: string | null = null): ListRequest {
  return {
    kind,
    key: null,
    categorySlug,
    completion: null,
    languageCode: null,
    sortOrder: null,
  };
}

/**
 * Trending, with the genre chips under it when asked for. It lists only stories people
 * are reading (the 'trending' list, AUDIT-2), so it never repeats the Completed shelf's unread
 * classics. With fewer than five in the reader's languages it fills up with other languages, and
 * under five it doesn't show (S1-E5-24); with genre chips it stays and says so when it is empty.
 *
 * @param props.withGenreChips - true on a member's Home (board A01), false on the landing
 * @param props.title - the row's title when the page has its own (S1-E11-94)
 * @returns the shelf
 */
export function TrendingShelf({
  withGenreChips = false,
  title,
}: {
  withGenreChips?: boolean;
  title?: string;
}) {
  const { t } = useTranslation();
  const { categories } = useStoryCategories();
  const [genre, setGenre] = useState(allGenres);
  // Step 1: "Every genre", then every category in the categories table's order.
  const options = [
    { value: allGenres, label: t('website.allGenres') },
    ...categories.map((category) => ({
      value: category.slug,
      label: t(`categories.${category.slug}`, { ns: 'writing' }),
    })),
  ];
  const showChips = withGenreChips && categories.length > 0;
  // Step 2: the row for the chosen genre; an empty genre says so instead of vanishing.
  return (
    <DiscoverShelf
      anchorId="trending"
      title={title ?? t('website.trending')}
      request={shelfRequest('trending', genre === allGenres ? null : genre)}
      emptyNote={
        withGenreChips
          ? t(genre === allGenres ? 'website.noTrendingYet' : 'website.noTrending')
          : undefined
      }
      place={trendingPlace}
      toolbarPlacement="below"
      toolbar={
        showChips ? (
          <ChoiceChips
            label={t('website.genreChips')}
            options={options}
            value={genre}
            onChange={setGenre}
          />
        ) : undefined
      }
    />
  );
}

/**
 * Completed, the finished stories.
 *
 * @param props.title - the row's title when the page has its own (S1-E11-94)
 * @returns the shelf
 */
export function CompletedShelf({ title }: { title?: string }) {
  const { t } = useTranslation();
  return (
    <DiscoverShelf
      anchorId="completed"
      title={title ?? t('website.completed')}
      request={shelfRequest('completed')}
      // More than it shows, because the books of the row above are left out.
      rowSize={longShelfRows}
      place={trendingPlace + 1}
      // A new mix on every page load (Robert's decision card, 12 Dec 2026); Trending stays ranked.
      isShuffled
      // At most one Bible and one anthem, so neither fills the row (S1-E11-85).
      isVaried
    />
  );
}

/**
 * Both rows together: on a member's Home with the genre chips, and on the landing when it
 * couldn't load its words, so the stories still show.
 *
 * @param props.withGenreChips - true on a member's Home
 * @returns the shelves
 */
export function HomeShelves({ withGenreChips = false }: { withGenreChips?: boolean }) {
  return (
    <>
      <TrendingShelf withGenreChips={withGenreChips} />
      <CompletedShelf />
    </>
  );
}
