/**
 * useSavedSearchPage: what a saved-search page, "/discover/poetry/sad" or
 * "/discover/fiction/romance/sad", adds to a See all list (SAVED-1; Robert, 17 Dec 2026, proposal
 * 4 of the genres and tags doc: every filtered Discover result has one fixed address, and that
 * filtered search is the page).
 *
 * Such a page is the popular list with up to three filters (form, genre, mood) fixed by the path.
 * These hooks read the path back into those filters, name the page from the database's genre and
 * mood names and the locale file's form names, and give it the same search name the server's
 * first HTML has (server/saved-search-head.ts).
 * Who calls it: components/StoryListPage.tsx (the route) and hooks/useGenrePage.ts (the title).
 * What it calls: useGenres(), useMoods(), src/lib/savedSearch.ts and src/lib/listFormWords.ts.
 */
import { genreName } from '@/features/writing/api/genres';
import { moodName } from '@/features/writing/api/moods';
import { useGenres } from '@/features/writing/hooks/useGenres';
import { useMoods } from '@/features/writing/hooks/useMoods';
import {
  categoryForm,
  genreForm,
  savedSearchName,
  type ListPageForm,
  type SavedSearchLabels,
} from '@/lib/listFormWords';
import { parseSavedSearchSegments, type SavedSearchParts } from '@/lib/savedSearch';

import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import type { ListTitle } from './useListTitle';

/** What reading a saved-search path gives: still loading, no such search, or its filters. */
export type SavedSearchRoute =
  { state: 'loading' } | { state: 'unknown' } | { state: 'known'; parts: SavedSearchParts };

/**
 * Reads a saved-search path back into its filters. Which part is the genre and which the mood is
 * decided by the moods table, so the answer waits until the moods have loaded.
 *
 * @param segments - the parts after "/discover/", two or three
 * @returns loading, unknown, or the filters
 */
export function useSavedSearchRoute(segments: readonly string[]): SavedSearchRoute {
  const { moods, loadFailed } = useMoods();
  // The twelve moods always exist, so an empty list means it is still loading.
  if (moods.length === 0 && !loadFailed) return { state: 'loading' };
  const moodSlugs = new Set(moods.map((mood) => mood.slug));
  const parts = parseSavedSearchSegments(segments, (slug) => moodSlugs.has(slug));
  return parts === null ? { state: 'unknown' } : { state: 'known', parts };
}

/** The labels of a saved search, and whether each label it names exists. */
interface SavedSearchNames {
  labels: SavedSearchLabels;
  /** True once the genres and moods have loaded and one of the names is missing. */
  isUnknown: boolean;
}

/**
 * The form a saved search's stories take: its category's, else its genre's group's.
 *
 * @param parts - the filters
 * @param genreGroup - the genre's group, or null
 * @returns the form
 */
function savedSearchForm(parts: SavedSearchParts, genreGroup: string | null): ListPageForm {
  if (parts.categorySlug !== null) return categoryForm(parts.categorySlug);
  if (parts.genreSlug !== null) return genreForm(genreGroup);
  return 'any';
}

/** The labels of no saved search. */
const noLabels: SavedSearchLabels = {
  categoryName: null,
  genreSlug: null,
  genreName: null,
  moodName: null,
  form: 'any',
};

/**
 * One label's name: null when the search fixes no such filter, empty until its row has loaded.
 *
 * @param slug - the filter's slug, or null
 * @param name - the loaded row's name, or undefined while it loads
 * @returns the name, empty or null
 */
function labelName(slug: string | null | undefined, name: string | undefined): string | null {
  if (slug == null) return null;
  return name ?? '';
}

/**
 * Gives a function that names a saved search's labels in the interface language: the form from the
 * writing locale file, the genre and mood from the database. One call of the hook can name a whole
 * list of searches.
 *
 * @returns a function from the filters (null on any other list) to the labels and whether one is
 *   unknown
 */
function useSavedSearchNamer(): (parts: SavedSearchParts | null) => SavedSearchNames {
  const { t, i18n } = useDiscoveryTranslation();
  const { genres, isLoaded } = useGenres();
  const { moods } = useMoods();
  return (parts) => {
    // Step 1: no saved search names nothing.
    if (parts === null) return { labels: noLabels, isUnknown: false };
    // Step 2: find the genre and mood the path names.
    const genre = genres.find((known) => known.slug === parts.genreSlug);
    const mood = moods.find((known) => known.slug === parts.moodSlug);
    const { categorySlug } = parts;
    // Step 3: each name in the interface language; a missing one is empty until it loads.
    const labels: SavedSearchLabels = {
      categoryName:
        categorySlug === null ? null : t(`categories.${categorySlug}`, { ns: 'writing' }),
      genreSlug: parts.genreSlug,
      genreName: labelName(parts.genreSlug, genre && genreName(genre, i18n.language)),
      moodName: labelName(parts.moodSlug, mood && moodName(mood, i18n.language)),
      form: savedSearchForm(parts, genre?.groupKey ?? null),
    };
    // Step 4: an unknown genre (or an 18+ one the reader may not see) makes no such list.
    return { labels, isUnknown: parts.genreSlug !== null && isLoaded && genre === undefined };
  };
}

/**
 * Names one saved search's labels.
 *
 * @param parts - the filters, or null on any other list
 * @returns the labels and whether one is unknown
 */
export function useSavedSearchNames(parts: SavedSearchParts | null): SavedSearchNames {
  return useSavedSearchNamer()(parts);
}

/**
 * A saved-search page's title: the words people search with, the same as the server's first HTML
 * and the search result ("Sad poems and verse"; "Poezii și versuri: Trist"). SEO-PASS-1 (18 Dec
 * 2026) replaced the labels joined by a middot ("Poetry · Sad"), so the one heading matches the
 * search; the filter chips under it still show each label.
 *
 * @param listTitle - the popular list's own title, replaced here
 * @param parts - the filters the path fixes, or null on any other list
 * @returns the title to show (the list's own on any other list)
 */
export function useSavedSearchTitle(
  listTitle: ListTitle,
  parts: SavedSearchParts | null,
): ListTitle {
  const { i18n } = useDiscoveryTranslation();
  const { labels, isUnknown } = useSavedSearchNames(parts);
  if (parts === null) return listTitle;
  return { ...listTitle, title: savedSearchName(labels, i18n.language), lead: null, isUnknown };
}

/**
 * The names of several saved-search pages for search results, the same as the server's first HTML
 * ("Sad poems and verse").
 *
 * @param searches - the filters of each page
 * @returns the names, in the same order; empty for one whose words have not loaded yet
 */
export function useSavedSearchLinkNames(searches: readonly SavedSearchParts[]): string[] {
  const { i18n } = useDiscoveryTranslation();
  const namesOf = useSavedSearchNamer();
  return searches.map((parts) => savedSearchName(namesOf(parts).labels, i18n.language));
}

/**
 * One saved-search page's name for search results.
 *
 * @param parts - the filters the path fixes, or null on any other list
 * @returns the name, or null on any other list
 */
export function useSavedSearchName(parts: SavedSearchParts | null): string | null {
  const [name] = useSavedSearchLinkNames(parts === null ? [] : [parts]);
  return name ?? null;
}
