/**
 * useGenrePage: what a genre page, "/discover/g/<genre>", adds to a See all list (bundle
 * SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added later, gets a page of its own for
 * search engines, made from the database with no AI).
 *
 * A genre page is the popular list with its genre fixed by the path (listFromParams()). These
 * hooks give it the genre's name as its title and keep the genre in the path when filters change.
 * Who calls it: components/StoryListPage.tsx (KnownListPage). What it calls: useGenres() (the
 * genres table), listAddress() and genrePageAddress(), and the router to move between pages.
 */
import { useNavigate, useSearchParams } from 'react-router';

import { genreName } from '@/features/writing/api/genres';
import { useGenres } from '@/features/writing/hooks/useGenres';

import type { ListRequest, SortOrder } from '../api/storyLists';
import { genrePageAddress, listAddress } from '../lib/listAddresses';
import { rememberSort } from '../lib/sortMemory';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import type { ListTitle } from './useListTitle';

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
 * Where a filter change goes on a genre page: the genre lives in the path, so the query string
 * never repeats it; picking another genre opens that genre's page, and "no genre" the popular list.
 *
 * @param next - the list with its new filters
 * @param pinnedGenre - the genre the path fixes, or null on any other list
 * @returns the address to open, or null to stay and only rewrite the query string
 */
export function genrePageMove(next: ListRequest, pinnedGenre: string | null): string | null {
  if (pinnedGenre === null || next.genreSlug === pinnedGenre) return null;
  const withoutGenre = listAddress({ ...next, genreSlug: null });
  if (next.genreSlug == null) return withoutGenre;
  // The filters and sort stay; only the path changes to the new genre.
  const query = new URL(withoutGenre, window.location.origin).search;
  return `${genrePageAddress(next.genreSlug)}${query}`;
}

/**
 * The handler for a filter or sort change on a See all list.
 *
 * @param sortOrder - the sort in use, so a new one is remembered for this tab (S1-E5-02)
 * @param pinnedGenre - the genre the path fixes, or null on any other list
 * @returns a function that applies the new filters
 */
export function useListChange(
  sortOrder: SortOrder,
  pinnedGenre: string | null,
): (next: ListRequest) => void {
  const navigate = useNavigate();
  const [, setSearch] = useSearchParams();
  return (next: ListRequest) => {
    // Step 1: a new sort is kept for the next list in this tab (S1-E5-02, fourth criterion).
    if (next.sortOrder !== sortOrder) rememberSort(next.sortOrder);
    // Step 2: on a genre page, another genre (or none) is another page.
    const move = genrePageMove(next, pinnedGenre);
    if (move !== null) {
      void navigate(move);
      return;
    }
    // Step 3: otherwise the query string changes in place, with no new history entry per click.
    const stay = pinnedGenre === null ? next : { ...next, genreSlug: null };
    setSearch(new URL(listAddress(stay), window.location.origin).searchParams, { replace: true });
  };
}
