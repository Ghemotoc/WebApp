/**
 * Counts one finished search (SEARCH-2e), so staff can see how often search finds nothing.
 *
 * Three facts only: the size of the result (none, 1 to 5, 6 or more), whether a corrected
 * spelling was used and whether filters were read from the words. Never the words, never who
 * (CLAUDE.md rules 7 and 12).
 * Who calls it: hooks/useSearchMeasure.ts. What it calls next: count_search()
 * (…_search_2e_measures.sql), which adds one to today's row in search_counts.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** A search's result in one of three sizes, so no count can single out a search. */
export type SearchResultSize = 'none' | 'few' | 'many';

/** What the page tells count_search() about one finished search. */
export interface SearchMeasure {
  resultSize: SearchResultSize;
  usedCorrection: boolean;
  usedFilters: boolean;
}

/**
 * Turns a story count into one of the three sizes.
 *
 * @param storyCount - how many stories the search found
 * @returns 'none' for 0, 'few' for 1 to 5, 'many' for 6 or more
 */
export function resultSizeOf(storyCount: number): SearchResultSize {
  if (storyCount <= 0) return 'none';
  if (storyCount <= 5) return 'few';
  return 'many';
}

/**
 * Adds one search to today's totals.
 *
 * @param client - the shared Supabase client
 * @param measure - the size and the two yes-or-no facts
 * Errors: throws when the database refuses; the caller logs it, because a missed count only
 *   makes a total one smaller.
 */
export async function countSearch(client: AppSupabaseClient, measure: SearchMeasure) {
  const { error } = await client.rpc('count_search', {
    result_size: measure.resultSize,
    used_correction: measure.usedCorrection,
    used_filters: measure.usedFilters,
  });
  if (error !== null) throw new Error(`Could not count the search: ${error.message}`);
}
