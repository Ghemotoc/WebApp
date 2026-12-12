/**
 * useSearchSuggestion: the corrected search for a misspelt one (SEARCH-2a, boards A08b and A08c).
 *
 * Who calls it: SearchResults. What it calls: fetchSearchSuggestion() → search_suggestion().
 * Which suggestion comes back depends on who is reading (a story above the reader's age, or by a
 * blocked writer, never counts), so signing in reads it again.
 */
import { useQuery } from '@tanstack/react-query';

import { requireClient } from '@/features/account/hooks/useMyNames';
import { useSession } from '@/features/auth/hooks/useSession';

import { fetchSearchSuggestion } from '../api/search';
import { isSearchable } from '../lib/searchAddresses';

/**
 * Reads the suggestion for one search. A failed read counts as no suggestion: the results still
 * show, only the extra line is missing.
 *
 * @param term - what the reader typed
 * @returns the suggestion, null when there is none (or while it loads), and whether it is known
 */
export function useSearchSuggestion(term: string): { suggestion: string | null; isKnown: boolean } {
  const { userId } = useSession();
  const query = useQuery({
    queryKey: ['search', 'suggestion', term, userId],
    queryFn: async () => fetchSearchSuggestion(await requireClient(), term),
    enabled: isSearchable(term),
    staleTime: 5 * 60 * 1000,
    retry: false,
  });
  // Step 1: a term too short to search has no suggestion, and is known at once.
  if (!isSearchable(term)) return { suggestion: null, isKnown: true };
  // Step 2: a failed read is known too, with no suggestion, so the page doesn't wait on it.
  if (query.isError) return { suggestion: null, isKnown: true };
  return { suggestion: query.data ?? null, isKnown: query.isSuccess };
}
