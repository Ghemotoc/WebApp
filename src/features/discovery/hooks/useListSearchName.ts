/**
 * The name a category, genre, mood or saved-search (SAVED-1) list page shows in search results and the browser tab, with its
 * form's search words ("Romance: stories and novels"; SEARCHWORDS-1), the same as the server's
 * first HTML (server/list-page-head.ts), so the title doesn't change once the app runs.
 *
 * Who calls it: StoryListPage, for its <title>.
 * What it calls: src/lib/listFormWords.ts and useGenres (each genre's group).
 */
import { useGenres } from '@/features/writing/hooks/useGenres';
import {
  categoryForm,
  genreForm,
  listSearchName,
  moodSearchName,
  type ListPageForm,
} from '@/lib/listFormWords';

import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { pinnedGenreOf, type PinnedLabel } from './useGenrePage';
import { useSavedSearchName } from './useSavedSearchPage';

/**
 * Picks the list page's form.
 *
 * @param kind - the list's kind
 * @param listKey - its category slug, tag or username
 * @param genreGroup - the pinned genre's group, or null on any other list
 * @param isGenrePage - true on a genre's own page
 * @returns the form, or "any" for every other list
 */
function listForm(
  kind: string,
  listKey: string | null,
  genreGroup: string | null,
  isGenrePage: boolean,
): ListPageForm {
  if (isGenrePage) return genreForm(genreGroup);
  if (kind === 'category' && listKey !== null) return categoryForm(listKey);
  return 'any';
}

/**
 * The list page's name for search results.
 *
 * @param name - the page's name as the screen shows it
 * @param kind - the list's kind
 * @param listKey - its category slug, tag or username
 * @param pinned - the genre or mood the path fixes, or null
 * @returns the name with its form words, or the name alone
 */
export function useListSearchName(
  name: string,
  kind: string,
  listKey: string | null,
  pinned: PinnedLabel,
): string {
  const { i18n } = useDiscoveryTranslation();
  const { genres } = useGenres();
  // SAVED-1: a saved search says "Sad poems and verse", as the server's first HTML does.
  const savedName = useSavedSearchName(pinned?.field === 'saved' ? pinned.parts : null);
  if (savedName !== null) return savedName;
  // MOODS-3: a mood page says "Sad: stories and poems", as the server's first HTML does.
  if (pinned?.field === 'moodSlug') return moodSearchName(name, i18n.language);
  const pinnedGenre = pinnedGenreOf(pinned);
  const genre = genres.find((known) => known.slug === pinnedGenre);
  const form = listForm(kind, listKey, genre?.groupKey ?? null, pinnedGenre !== null);
  return listSearchName({ name, form, genreSlug: pinnedGenre }, i18n.language);
}
