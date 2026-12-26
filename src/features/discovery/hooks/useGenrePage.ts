/**
 * useGenrePage: what a genre page, "/discover/g/<genre>", or a mood page, "/discover/m/<mood>",
 * adds to a See all list (bundle SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added
 * later, gets a page of its own for search engines, made from the database with no AI; MOODS-3,
 * Robert, 17 Dec 2026: every mood too).
 *
 * Such a page is the popular list with its genre or mood fixed by the path (listFromParams()).
 * These hooks give it the genre's or mood's name as its title and keep it in the path when
 * filters change.
 * SAVED-1 (Robert, 17 Dec 2026): a saved-search page, "/discover/poetry/sad", fixes two or three
 * filters (form, genre, mood) the same way, and a filter change on any of these pages opens the
 * one address of the new combination (savedSearchPath()).
 * Who calls it: components/StoryListPage.tsx (KnownListPage). What it calls: useGenres() (the
 * genres table), useMoods() (the moods table), listAddress(), savedSearchPath(), and the router to
 * move between pages.
 */
import { useNavigate, useSearchParams } from 'react-router';

import { genreName } from '@/features/writing/api/genres';
import { moodName } from '@/features/writing/api/moods';
import { useGenres } from '@/features/writing/hooks/useGenres';
import { useMoods } from '@/features/writing/hooks/useMoods';
import { savedSearchPath, savedSearchSize, type SavedSearchParts } from '@/lib/savedSearch';

import type { ListRequest, SortOrder } from '../api/storyLists';
import { listSearchOf } from '../lib/cookbookChips';
import { listAddress } from '../lib/listAddresses';
import { rememberSort } from '../lib/sortMemory';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import type { ListTitle } from './useListTitle';
import { useSavedSearchTitle } from './useSavedSearchPage';

/**
 * The filters a page's path fixes: one genre or mood (SEO-FIX-6, MOODS-3), a saved search's two
 * or three (SAVED-1), or null on any other list.
 */
export type PinnedLabel =
  | { field: 'genreSlug' | 'moodSlug'; slug: string }
  | { field: 'saved'; parts: SavedSearchParts }
  | null;

/**
 * The label a route's path fixes.
 *
 * @param params - the route's genreSlug and moodSlug
 * @returns the genre or the mood, or null
 */
export function pinnedLabelOf(params: { genreSlug?: string; moodSlug?: string }): PinnedLabel {
  if (params.genreSlug !== undefined) return { field: 'genreSlug', slug: params.genreSlug };
  if (params.moodSlug !== undefined) return { field: 'moodSlug', slug: params.moodSlug };
  return null;
}

/**
 * The genre a pinned label names, or null for a mood or no label.
 *
 * @param pinned - the label the path fixes
 * @returns the genre slug or null
 */
export function pinnedGenreOf(pinned: PinnedLabel): string | null {
  return pinned?.field === 'genreSlug' ? pinned.slug : null;
}

/**
 * The form, genre and mood a page's path fixes, as one saved search's parts (SAVED-1).
 *
 * @param pinned - the filters the path fixes
 * @returns the parts, each null when the path leaves it open; every part null with no pin
 */
export function pinnedPartsOf(pinned: PinnedLabel): SavedSearchParts {
  if (pinned === null) return { categorySlug: null, genreSlug: null, moodSlug: null };
  if (pinned.field === 'saved') return pinned.parts;
  return {
    categorySlug: null,
    genreSlug: pinned.field === 'genreSlug' ? pinned.slug : null,
    moodSlug: pinned.field === 'moodSlug' ? pinned.slug : null,
  };
}

/**
 * Lays the filters a path fixes over a list's request, whatever the query string says.
 *
 * @param request - the list from the address
 * @param pinned - the filters the path fixes
 * @returns the request with them set
 */
export function withPinnedFilters(request: ListRequest, pinned: PinnedLabel): ListRequest {
  const parts = pinnedPartsOf(pinned);
  return {
    ...request,
    ...(parts.categorySlug === null ? {} : { categorySlug: parts.categorySlug }),
    ...(parts.genreSlug === null ? {} : { genreSlug: parts.genreSlug }),
    ...(parts.moodSlug === null ? {} : { moodSlug: parts.moodSlug }),
  };
}

/**
 * Takes the filters a path fixes out of a request, so the query string never repeats them.
 *
 * @param request - the list
 * @param pinned - the filters the path fixes
 * @returns the request without them
 */
function withoutPinnedFilters(request: ListRequest, pinned: PinnedLabel): ListRequest {
  const parts = pinnedPartsOf(pinned);
  return {
    ...request,
    ...(parts.categorySlug === null ? {} : { categorySlug: null }),
    ...(parts.genreSlug === null ? {} : { genreSlug: null }),
    ...(parts.moodSlug === null ? {} : { moodSlug: null }),
  };
}

/**
 * A genre page's title: the genre's own name from the database, in the interface language, so a
 * genre staff add later is named with no code change. The page is "no such list" once the genres
 * have loaded without it (an unknown slug, or an 18+ genre for a reader who may not see it).
 *
 * @param listTitle - the popular list's own title, replaced here
 * @param pinnedGenre - the genre the path fixes, or null on any other list
 * @returns the title to show (the list's own when there is no genre in the path)
 */
export function useGenreTitle(listTitle: ListTitle, pinnedGenre: string | null): ListTitle {
  const { i18n } = useDiscoveryTranslation();
  const { genres, isLoaded } = useGenres();
  if (pinnedGenre === null) return listTitle;
  const genre = genres.find((known) => known.slug === pinnedGenre);
  return {
    ...listTitle,
    title: genre === undefined ? '' : genreName(genre, i18n.language),
    lead: null,
    isUnknown: isLoaded && genre === undefined,
  };
}

/**
 * A mood page's title (MOODS-3): the mood's own name from the database, in the interface
 * language. The page is "no such list" once the moods have loaded without it.
 *
 * @param listTitle - the popular list's own title, replaced here
 * @param pinnedMood - the mood the path fixes, or null on any other list
 * @returns the title to show (the list's own when there is no mood in the path)
 */
export function useMoodTitle(listTitle: ListTitle, pinnedMood: string | null): ListTitle {
  const { i18n } = useDiscoveryTranslation();
  const { moods, loadFailed } = useMoods();
  if (pinnedMood === null) return listTitle;
  const mood = moods.find((known) => known.slug === pinnedMood);
  // The twelve moods always exist, so an empty list means it is still loading.
  const isLoaded = moods.length > 0 || loadFailed;
  return {
    ...listTitle,
    title: mood === undefined ? '' : moodName(mood, i18n.language),
    lead: null,
    isUnknown: isLoaded && mood === undefined,
  };
}

/**
 * The page title for a genre or mood page, or the list's own title on any other list.
 *
 * @param listTitle - the list's own title
 * @param pinned - the genre or mood the path fixes, or null
 * @returns the title to show
 */
export function usePinnedLabelTitle(listTitle: ListTitle, pinned: PinnedLabel): ListTitle {
  const genreTitle = useGenreTitle(listTitle, pinnedGenreOf(pinned));
  const moodTitle = useMoodTitle(genreTitle, pinned?.field === 'moodSlug' ? pinned.slug : null);
  // SAVED-1: a saved search names its labels in their one order ("Poetry · Sad").
  return useSavedSearchTitle(moodTitle, pinned?.field === 'saved' ? pinned.parts : null);
}

/**
 * Whether two saved searches fix the same filters.
 *
 * @param first - one
 * @param second - the other
 * @returns true when form, genre and mood are the same
 */
function isSameSearch(first: SavedSearchParts, second: SavedSearchParts): boolean {
  return (
    first.categorySlug === second.categorySlug &&
    first.genreSlug === second.genreSlug &&
    first.moodSlug === second.moodSlug
  );
}

/**
 * Where a filter change goes on a genre, mood or saved-search page: the fixed filters live in the
 * path, so the query string never repeats them; a new combination opens its own one address
 * (savedSearchPath(): "/discover/g/romance", "/discover/poetry/sad"), a form alone its category
 * page, and no filter (or a combination with no address) the popular list.
 *
 * @param next - the list with its new filters
 * @param pinned - the filters the path fixes, or null on any other list
 * @returns the address to open, or null to stay and only rewrite the query string
 */
export function genrePageMove(next: ListRequest, pinned: PinnedLabel): string | null {
  if (pinned === null) return null;
  // Step 1: the combination after the change; the same one stays on this page.
  const nextParts: SavedSearchParts = {
    categorySlug: next.categorySlug,
    genreSlug: next.genreSlug ?? null,
    moodSlug: next.moodSlug ?? null,
  };
  if (isSameSearch(nextParts, pinnedPartsOf(pinned))) return null;
  // Step 2: the other filters and the sort stay in the query string.
  const unpinned = { ...next, categorySlug: null, genreSlug: null, moodSlug: null };
  const query = new URL(listAddress(unpinned), window.location.origin).search;
  // Step 3: the new combination's own address, if it has one.
  const path = savedSearchPath(nextParts);
  if (path !== null) return `${path}${query}`;
  if (savedSearchSize(nextParts) === 1 && nextParts.categorySlug !== null)
    return `${listAddress({ ...unpinned, kind: 'category', key: nextParts.categorySlug })}`;
  return listAddress(next);
}

/**
 * The handler for a filter or sort change on a See all list.
 *
 * @param sortOrder - the sort the reader picked, or null, so a new one is remembered for this tab
 *   (S1-E5-02)
 * @param pinned - the genre or mood the path fixes, or null on any other list
 * @returns a function that applies the new filters
 */
export function useListChange(
  sortOrder: SortOrder | null,
  pinned: PinnedLabel,
): (next: ListRequest) => void {
  const navigate = useNavigate();
  const [, setSearch] = useSearchParams();
  return (next: ListRequest) => {
    // Step 1: a new sort is kept for the next list in this tab (S1-E5-02, fourth criterion).
    if (next.sortOrder !== sortOrder) rememberSort(next.sortOrder);
    // Step 2: on a genre, mood or saved-search page, another combination is another page.
    const move = genrePageMove(next, pinned);
    if (move !== null) {
      void navigate(move);
      return;
    }
    // Step 3: otherwise the query string changes in place, with no new history entry per click.
    const stay = withoutPinnedFilters(next, pinned);
    // COOK-4e: the cookbook chips ride along on a cookery genre page.
    setSearch(listSearchOf(stay), { replace: true });
  };
}
