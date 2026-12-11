/**
 * Reads the search measures for the staff Metrics page (SEARCH-2e): searches a week and how many
 * found nothing, used a corrected spelling or had filters read from their words.
 *
 * Who calls it: hooks/useSearchMeasures.ts.
 * What it calls next: admin_search_measures() (…_search_2e_measures.sql), which answers only the
 * owner and admins in a staff session, like the March numbers. Totals only: never the words or
 * who searched.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { listOf, numberOrNull } from './marchNumbers';

/** One week of searches, newest first. */
export interface SearchWeek {
  /** The Monday the week starts on, as YYYY-MM-DD. */
  weekStart: string;
  searches: number;
  foundNothing: number;
  withCorrection: number;
  withFilters: number;
}

/**
 * The answer in the page's words; a week without a start date is left out.
 *
 * @param answer - what admin_search_measures() returned
 * @returns the weeks, newest first
 */
export function searchWeeksFromAnswer(answer: Json): SearchWeek[] {
  return listOf(answer).flatMap((week) => {
    if (typeof week.week_start !== 'string') return [];
    return [
      {
        weekStart: week.week_start,
        searches: numberOrNull(week.searches) ?? 0,
        foundNothing: numberOrNull(week.found_nothing) ?? 0,
        withCorrection: numberOrNull(week.with_correction) ?? 0,
        withFilters: numberOrNull(week.with_filters) ?? 0,
      },
    ];
  });
}

/**
 * Loads the last eight weeks.
 *
 * @param client - the shared Supabase client
 * @returns the weeks, newest first
 * Errors: throws when the database refuses (not_allowed) or can't be reached.
 */
export async function fetchSearchMeasures(client: AppSupabaseClient): Promise<SearchWeek[]> {
  const { data, error } = await client.rpc('admin_search_measures', { week_count: 8 });
  if (error !== null) throw new Error(`Could not load the search numbers: ${error.message}`);
  return searchWeeksFromAnswer(data);
}

/**
 * A share as a whole percentage, or null when there is nothing to divide.
 *
 * @param part - how many
 * @param whole - out of how many
 * @returns the percentage, rounded
 */
export function percentOf(part: number, whole: number): number | null {
  if (whole <= 0) return null;
  return Math.round((part / whole) * 100);
}
