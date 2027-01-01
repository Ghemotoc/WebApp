/**
 * useStoryShelf: the first 21 stories of a list, for one shelf (story S1-E5-01), or the first 50 for
 * a lower row on Read or Home, which leaves out what the rows above it show (S1-E20-05).
 *
 * Who calls it: DiscoverShelf. What it calls: api/storyLists.ts → browse_stories(). A shelf shows
 * 20 and ends with "View more" when the list holds more (CLAUDE.md rule 20); asking for 21 is how
 * it knows, and the total names the count ("View all 54 in Recently updated").
 * A public shelf with fewer than five stories in the reader's languages is read once more in every
 * language, theirs first (S1-E5-24; lib/shelfMinimum.ts).
 */
import { keepPreviousData, useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useReadingLanguageFilter } from '@/features/language/hooks/useReadingLanguages';
import { getSupabaseClient, type AppSupabaseClient } from '@/lib/supabase';
import { everyLanguage, shelfRows, type ReaderLanguages } from '@/lib/storyListQuestion';

import { fetchStoryList, type ListRequest, type StoryListPage } from '../api/storyLists';
import { hasShelfMinimum, isUnderShelfMinimum } from '../lib/shelfMinimum';

/** The first part of every list's cache key, so a block or a follow can refresh them all. */
export const storyListQueryKey = 'story-list';

/**
 * Reads a shelf's stories, filled up with other languages when the reader's hold too few.
 *
 * The database applies the same rules to both reads: ratings, blocks, moderation and the countries
 * a work may not show in. The list keeps its own order, so "Popular" fills up with popular stories.
 *
 * @param client - the shared Supabase client
 * @param request - the list
 * @param reading - the languages the reader reads, and whether they are only the default
 * @param rowSize - how many stories to ask for
 * @returns the page; isFilledUp says that it holds every language
 * Errors: throws when the database can't be reached or refuses the list.
 */
async function fetchShelf(
  client: AppSupabaseClient,
  request: ListRequest,
  reading: ReaderLanguages,
  rowSize: number,
): Promise<StoryListPage> {
  const firstRows = { pageSize: rowSize, offset: 0 };
  // Step 1: the list in the reader's languages.
  const page = await fetchStoryList(client, request, {
    ...firstRows,
    reader: reading,
  });
  if (!hasShelfMinimum(request) || !isUnderShelfMinimum(page.stories)) return page;
  // Step 2: too few for a shelf, so the same list in every language, the reader's first.
  const filled = await fetchStoryList(
    client,
    { ...request, languageCode: everyLanguage },
    { ...firstRows, reader: reading, languagesFirst: reading.languages.join(',') },
  );
  return { ...filled, isFilledUp: true };
}

/**
 * Loads a shelf.
 *
 * @param request - the list
 * @param rowSize - how many stories to ask for; two places that show the same list must ask for the
 *   same number, or the page asks twice
 * @returns shelf (null while loading), isLoaded, loadFailed
 */
export function useStoryShelf(request: ListRequest, rowSize: number = shelfRows) {
  const { userId, isKnown } = useSession();
  // The languages the reader reads (MARKETS-2c); null until known, so the list loads once.
  const reading = useReadingLanguageFilter();
  const { i18n } = useTranslation();
  const shelf = useQuery<StoryListPage>({
    // What each person sees differs (ratings, blocks, follows), so the key names them.
    // TRANSLATE-1b: a story in several languages is listed in the page's language, so the
    // list is read again when the interface language changes.
    queryKey: [
      storyListQueryKey,
      'shelf',
      request,
      rowSize,
      userId,
      reading.languages,
      reading.isDefault,
      i18n.language,
    ],
    // A shelf whose filter changes (the home page's genre chips, LOOK-3) keeps its stories until
    // the new ones arrive, so the row and its controls never vanish while it loads.
    placeholderData: keepPreviousData,
    enabled: isKnown && reading.languages !== null,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      const reader = {
        languages: reading.languages ?? [],
        isDefault: reading.isDefault,
        interfaceLanguage: i18n.language,
      };
      return fetchShelf(client, request, reader, rowSize);
    },
  });
  return { shelf: shelf.data ?? null, isLoaded: shelf.isSuccess, loadFailed: shelf.isError };
}
