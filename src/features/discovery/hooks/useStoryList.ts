/**
 * useStoryList: every story of a list, 20 at a time (user story 1.5: "Show 20 more"), for a See
 * all page (story S1-E5-09).
 *
 * Who calls it: StoryListPage. What it calls: api/storyLists.ts → browse_stories(). "Show 20 more"
 * asks for the next 24 after the ones shown; the database keeps the same order on every page, so
 * pages never overlap (S1-E5-09, third criterion).
 */
import { useInfiniteQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';
import { useReadingLanguageFilter } from '@/features/language/hooks/useReadingLanguages';
import { storiesBefore, storiesPerPage } from '@/lib/pageNumbers';
import { getSupabaseClient } from '@/lib/supabase';

import {
  fetchStoryList,
  languagesFirstFor,
  type ListedStory,
  type ListRequest,
  type StoryListPage,
} from '../api/storyLists';

import { storyListQueryKey } from './useStoryShelf';

/**
 * Where the next page starts.
 *
 * @param lastPage - the page just read
 * @param _allPages - every page so far (not needed)
 * @param lastOffset - where the page just read started
 * @returns the offset of the next page, or undefined when the list ends here
 */
function nextOffset(
  lastPage: StoryListPage,
  _allPages: StoryListPage[],
  lastOffset: number,
): number | undefined {
  const next = lastOffset + lastPage.stories.length;
  return next < lastPage.total && lastPage.stories.length > 0 ? next : undefined;
}

/**
 * Follows one list, page by page.
 *
 * @param request - the list, its filters and its sort
 * @param isReady - false while something the list needs isn't known yet
 * @param startPage - the page the list starts on, counted from 1 ("?page=3"; S1-E5-35), or null for a list
 *   without page numbers
 * @returns total (null while loading), every story loaded so far, hasMore, loadMore(),
 *   isLoadingMore, isLoaded and loadFailed
 */
export function useStoryList(request: ListRequest, isReady = true, startPage: number | null = 1) {
  const { userId, isKnown } = useSession();
  // The languages the reader reads (MARKETS-2c); null until known, so the list loads once.
  const reading = useReadingLanguageFilter();
  const { i18n } = useTranslation();
  const pages = useInfiniteQuery({
    // TRANSLATE-1b: a story in several languages is listed in the page's language, so the
    // list is read again when the interface language changes.
    queryKey: [
      storyListQueryKey,
      'page',
      request,
      userId,
      reading.languages,
      reading.isDefault,
      i18n.language,
      startPage,
    ],
    enabled: isReady && isKnown && reading.languages !== null,
    initialPageParam: storiesBefore(startPage),
    getNextPageParam: nextOffset,
    queryFn: async ({ pageParam }) => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchStoryList(client, request, {
        pageSize: storiesPerPage,
        offset: pageParam,
        readingLanguages: reading.languages ?? [],
        // CLASSICS-ORDER: on the classics list, the reader's languages come first.
        languagesFirst: languagesFirstFor(request, {
          languages: reading.languages ?? [],
          isDefault: reading.isDefault,
          interfaceLanguage: i18n.language,
        }),
      });
    },
  });
  const loadedPages = pages.data?.pages ?? [];
  const stories: ListedStory[] = loadedPages.flatMap((page) => page.stories);
  const firstPage: StoryListPage | undefined = loadedPages[0];
  return {
    total: firstPage === undefined ? null : firstPage.total,
    /** The country that ranked a popular list (MARKETS-2d): undefined while loading. */
    popularIn: firstPage === undefined ? undefined : firstPage.popularIn,
    stories,
    hasMore: pages.hasNextPage,
    loadMore: () => void pages.fetchNextPage(),
    isLoadingMore: pages.isFetchingNextPage,
    isLoaded: pages.isSuccess,
    loadFailed: pages.isError,
  };
}
