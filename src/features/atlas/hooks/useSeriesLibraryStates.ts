/**
 * useSeriesLibraryStates: the reader's library state of every book on the series page (NEWLOOK-5b,
 * board B20), for the main button ("Continue book 2, chapter 14") and each book's thread line.
 *
 * Each book is read with the same query key as useStoryLibraryState, so the book blocks and the
 * story pages share one cached answer per book instead of asking twice.
 * Who calls it: PublicSeriesPage. What it calls: fetchStoryLibraryState → story_library_state().
 */
import { useQueries } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';
import { fetchStoryLibraryState, type StoryLibraryState } from '@/features/library/api/library';
import { libraryQueryKey } from '@/features/library/libraryQueryKey';

import type { PublicSeriesBook } from '../api/series';

/**
 * Reads every book's library state.
 *
 * @param books - the books in order
 * @returns each book's state in the same order (null while loading, signed out or not shelved)
 */
export function useSeriesLibraryStates(books: PublicSeriesBook[]): (StoryLibraryState | null)[] {
  const { userId, isKnown } = useSession();
  const results = useQueries({
    queries: books.map((book) => ({
      queryKey: [libraryQueryKey, 'story', book.slug, userId],
      // A visitor has no library, so nothing is asked until someone is signed in.
      enabled: isKnown && userId !== null,
      queryFn: async () => fetchStoryLibraryState(await requireClient(), book.slug),
    })),
  });
  return results.map((result) => result.data ?? null);
}
