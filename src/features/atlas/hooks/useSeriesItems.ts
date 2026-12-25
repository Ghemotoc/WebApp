/**
 * The series side of a book's Atlas pages (story PREMIUM-2b, board E42): which series the book is
 * in, the series items it doesn't use yet ("Add from the series"), and the two changes, putting
 * one of the book's items into the series and starting to use a series item.
 *
 * Who calls it: CharactersPage, BiblePage, IdeasPage, AtlasSectionNav, StorySwitcher and the
 * series components (AddFromSeriesDialog, SeriesShareLine). What it calls: useMySeries (the
 * writer's series, already cached for the series pages) and api/seriesItems.ts through TanStack
 * Query.
 */
import { useQuery, useQueryClient } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { storyBibleQueryKey } from '../api/bible';
import { storyCastQueryKey } from '../api/characters';
import { storyIdeasQueryKey } from '../api/ideas';
import { atlasSectionCountsQueryKey } from '../api/sectionCounts';
import { storyPlanQueryKey } from '../api/storyPlans';
import {
  addSeriesItemToBook,
  fetchSeriesItemsToAdd,
  moveItemToSeries,
  seriesItemsToAddQueryKey,
  type SeriesItemKind,
  type SeriesItemToAdd,
} from '../api/seriesItems';
import { useMySeries } from './useSeries';

/** The series a book is in, as the side menu and the switcher show it. */
export interface BookSeriesLink {
  slug: string;
  name: string;
}

/**
 * Finds the series one book is in, from the writer's series list.
 *
 * @param storySlug - the book's address
 * @returns the series, null for a book in no series, or undefined while the list loads
 */
export function useBookSeries(storySlug: string): BookSeriesLink | null | undefined {
  const { series } = useMySeries();
  // Step 1: still loading (or not signed in yet): say nothing for now.
  if (series === undefined) return undefined;
  // Step 2: the one series whose books include this one; a book is in one series at most.
  const found = series.find((oneSeries) => oneSeries.books.some((book) => book.slug === storySlug));
  return found === undefined ? null : { slug: found.slug, name: found.name };
}

/**
 * Follows the series items one book doesn't use yet, for "Add from the series".
 *
 * @param storySlug - the book's address
 * @param isWanted - false until the dialog opens, so the list is read only when needed
 * @returns the items (undefined while loading) and loadFailed
 */
export function useSeriesItemsToAdd(storySlug: string, isWanted: boolean) {
  const { userId } = useSession();
  const query = useQuery<SeriesItemToAdd[]>({
    queryKey: seriesItemsToAddQueryKey(userId, storySlug),
    queryFn: async () => fetchSeriesItemsToAdd(await requireClient(), storySlug),
    enabled: isWanted && userId !== null && storySlug !== '',
  });
  return { items: query.data, loadFailed: query.isError };
}

/**
 * The two series changes for one book. After either, every book's cast, Story world and ideas
 * are read again, because a series item shows in every book that uses it.
 *
 * @param storySlug - the book open now
 * @returns moveToSeries() and addToBook(), which throw when the database refuses (hint "premium"
 *   once premium closes), and refresh() for a change made elsewhere (a book joining, PREMIUM-2c)
 */
export function useSeriesItemChangers(storySlug: string) {
  const { userId } = useSession();
  const queryClient = useQueryClient();

  /** Reads again every list a series item can show in. */
  async function refresh() {
    // The first two parts of each key name the list and the writer, so every book refreshes.
    const prefixes = [
      storyCastQueryKey(userId, storySlug).slice(0, 2),
      storyBibleQueryKey(userId, storySlug).slice(0, 2),
      storyIdeasQueryKey(userId, storySlug).slice(0, 2),
      seriesItemsToAddQueryKey(userId, storySlug).slice(0, 2),
      storyPlanQueryKey(userId, storySlug).slice(0, 2),
      atlasSectionCountsQueryKey(userId, storySlug).slice(0, 2),
    ];
    await Promise.all(
      prefixes.map(async (queryKey) => queryClient.invalidateQueries({ queryKey })),
    );
  }

  return {
    refresh,
    /** Puts one of this book's items into the series. */
    moveToSeries: async (kind: SeriesItemKind, itemId: string) => {
      await moveItemToSeries(await requireClient(), kind, itemId);
      await refresh();
    },
    /** Starts using a series character or entry in this book. */
    addToBook: async (kind: 'character' | 'entry', itemId: string) => {
      await addSeriesItemToBook(await requireClient(), storySlug, kind, itemId);
      await refresh();
    },
  };
}
