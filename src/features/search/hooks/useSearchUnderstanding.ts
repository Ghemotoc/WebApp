/**
 * useSearchUnderstanding: the filters a search names in plain words (SEARCH-2c, board A08b).
 *
 * Who calls it: SearchResults. What it calls: fetchSearchUnderstanding() → understand_search().
 * A search that is the title of a story the reader may see is not read as filters, and which
 * stories a reader may see depends on who is reading, so signing in reads it again.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchSearchUnderstanding } from '../api/search';
import { isSearchable } from '../lib/searchAddresses';
import type { SearchUnderstanding } from '../lib/searchUnderstanding';

/**
 * Reads what a search names. A failed read counts as nothing read: the search runs as typed.
 *
 * @param term - what the reader typed
 * @param isWanted - false after "Search for … instead", which keeps the words exactly as typed
 * @returns the parts, null when nothing is read (or while it loads), and whether it is known
 */
export function useSearchUnderstanding(
  term: string,
  isWanted: boolean,
): { understanding: SearchUnderstanding | null; isKnown: boolean } {
  const { userId } = useSession();
  const isAsked = isWanted && isSearchable(term);
  const query = useQuery({
    queryKey: ['search', 'understanding', term, userId],
    queryFn: async () => fetchSearchUnderstanding(await requireClient(), term),
    enabled: isAsked,
    staleTime: 5 * 60 * 1000,
    retry: false,
  });
  // Step 1: nothing to read: known at once.
  if (!isAsked) return { understanding: null, isKnown: true };
  // Step 2: a failed read is known too, so the page shows the search as typed.
  if (query.isError) return { understanding: null, isKnown: true };
  return { understanding: query.data ?? null, isKnown: query.isSuccess };
}
