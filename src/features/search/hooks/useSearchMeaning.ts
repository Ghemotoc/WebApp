/**
 * useSearchMeaning: the meaning vector of a search's words, while the semantic_search switch is
 * on (SEARCH-2d).
 *
 * Who calls it: SearchResults. What it calls: fetchSearchMeaning() → /api/search.
 * Only the "Best match" sort uses meaning (the other sorts order by date or reads), so it is
 * asked for only then. The list waits until the meaning is known, at most 300 ms (safety rule 7
 * of the SEARCH-2 doc), so the results don't reorder in front of the reader.
 */
import { useQuery } from '@tanstack/react-query';

import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { fetchSearchMeaning } from '../api/searchMeaning';
import { isSearchable } from '../lib/searchAddresses';

/**
 * Reads the meaning of the words.
 *
 * @param words - the words left once filters are read
 * @param isBestMatch - true when the results are sorted by best match
 * @returns the vector as text (or null for words alone) and whether it is known yet
 */
export function useSearchMeaning(
  words: string,
  isBestMatch: boolean,
): { queryMeaning: string | null; isKnown: boolean } {
  const isSwitchedOn = useFeatureFlags().isOn('semantic_search', false);
  const isAsked = isSwitchedOn && isBestMatch && isSearchable(words);
  const query = useQuery({
    queryKey: ['search', 'meaning', words],
    queryFn: () => fetchSearchMeaning(words),
    enabled: isAsked,
    staleTime: 30 * 60 * 1000,
    retry: false,
  });
  // Step 1: meaning not wanted (or the switches not read yet, which counts as off): known at
  // once, words alone.
  if (!isAsked) return { queryMeaning: null, isKnown: true };
  // Step 2: the list waits for the answer; a slow or failed one is null (words alone).
  return { queryMeaning: query.data ?? null, isKnown: !query.isPending };
}
