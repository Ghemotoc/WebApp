/**
 * useGenrePage: what a genre page, "/discover/g/<genre>", or a mood page, "/discover/m/<mood>",
 * adds to a See all list (bundle SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added
 * later, gets a page of its own for search engines, made from the database with no AI; MOODS-3,
 * Robert, 17 Dec 2026: every mood too).
 *
 * Such a page is the popular list with its genre or mood fixed by the path (listFromParams()).
 * These hooks give it the genre's or mood's name as its title and keep it in the path when
 * filters change.
 * Who calls it: components/StoryListPage.tsx (KnownListPage). What it calls: useGenres() (the
 * genres table), useMoods() (the moods table), listAddress(), genrePageAddress() and
 * moodPageAddress(), and the router to move between pages.
 */
import { useNavigate, useSearchParams } from 'react-router';

import { genreName } from '@/features/writing/api/genres';
import { moodName } from '@/features/writing/api/moods';
import { useGenres } from '@/features/writing/hooks/useGenres';
import { useMoods } from '@/features/writing/hooks/useMoods';

import type { ListRequest, SortOrder } from '../api/storyLists';
import { genrePageAddress, listAddress, moodPageAddress } from '../lib/listAddresses';
import { rememberSort } from '../lib/sortMemory';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import type { ListTitle } from './useListTitle';

/** The genre or mood a page's path fixes (SEO-FIX-6, MOODS-3), or null on any other list. */
export type PinnedLabel = { field: 'genreSlug' | 'moodSlug'; slug: string } | null;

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
  return useMoodTitle(genreTitle, pinned?.field === 'moodSlug' ? pinned.slug : null);
}

/**
 * The address of a genre's or a mood's own page.
 *
 * @param field - which label
 * @param slug - its slug
 * @returns "/discover/g/<genre>" or "/discover/m/<mood>"
 */
function labelPageAddress(field: 'genreSlug' | 'moodSlug', slug: string): string {
  return field === 'genreSlug' ? genrePageAddress(slug) : moodPageAddress(slug);
}

/**
 * Where a filter change goes on a genre or mood page: the label lives in the path, so the query
 * string never repeats it; picking another one opens that page, and "none" the popular list.
 *
 * @param next - the list with its new filters
 * @param pinned - the genre or mood the path fixes, or null on any other list
 * @returns the address to open, or null to stay and only rewrite the query string
 */
export function genrePageMove(next: ListRequest, pinned: PinnedLabel): string | null {
  if (pinned === null) return null;
  const nextSlug = next[pinned.field];
  if (nextSlug === pinned.slug) return null;
  const withoutLabel = listAddress({ ...next, [pinned.field]: null });
  if (nextSlug == null) return withoutLabel;
  // The filters and sort stay; only the path changes to the new genre or mood.
  const query = new URL(withoutLabel, window.location.origin).search;
  return `${labelPageAddress(pinned.field, nextSlug)}${query}`;
}

/**
 * The handler for a filter or sort change on a See all list.
 *
 * @param sortOrder - the sort in use, so a new one is remembered for this tab (S1-E5-02)
 * @param pinned - the genre or mood the path fixes, or null on any other list
 * @returns a function that applies the new filters
 */
export function useListChange(
  sortOrder: SortOrder,
  pinned: PinnedLabel,
): (next: ListRequest) => void {
  const navigate = useNavigate();
  const [, setSearch] = useSearchParams();
  return (next: ListRequest) => {
    // Step 1: a new sort is kept for the next list in this tab (S1-E5-02, fourth criterion).
    if (next.sortOrder !== sortOrder) rememberSort(next.sortOrder);
    // Step 2: on a genre or mood page, another one (or none) is another page.
    const move = genrePageMove(next, pinned);
    if (move !== null) {
      void navigate(move);
      return;
    }
    // Step 3: otherwise the query string changes in place, with no new history entry per click.
    const stay = pinned === null ? next : { ...next, [pinned.field]: null };
    setSearch(new URL(listAddress(stay), window.location.origin).searchParams, { replace: true });
  };
}
