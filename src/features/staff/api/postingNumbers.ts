/**
 * Reads how regularly members post for the staff Metrics page (story S1-E15-07, bundle
 * GROWTH-STATS-2).
 *
 * Who calls it: hooks/usePostingNumbers.ts.
 * What it calls next: admin_posting_numbers() (…_s1_e15_07_posting_numbers.sql), which answers
 * only the owner and admins in a staff session. Totals only: nothing here is about one person.
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { listOf, MarchNumbersError, numberOrNull } from './marchNumbers';

/** One week, as it stood on its last counted night. */
export interface PostingWeek {
  /** Its Monday, "YYYY-MM-DD", by the Romanian date. */
  startsOn: string;
  /** Members who published in 3 of the 4 weeks before that night, and in the last 7 days. */
  regularPosters: number;
  weeklyPosters: number;
  /** Members who joined 15 to 42 days before, and those who published within 14 days. */
  newcomers: number;
  newcomersPublished: number;
  /** First pieces out 15 to 42 days before, and those followed by another within 14 days. */
  firstPieces: number;
  secondPieces: number;
  /** First pieces out 2 to 29 days before, and those another member answered within 24 hours. */
  firstPiecesDue: number;
  firstPiecesAnswered: number;
}

/**
 * The answer in the page's words.
 *
 * @param answer - what admin_posting_numbers() returned
 * @returns the weeks, oldest first
 */
export function postingWeeksFromAnswer(answer: Json): PostingWeek[] {
  // Every count is always sent; 0 is only the safe reading of a broken answer.
  const count = (value: Json | undefined) => numberOrNull(value) ?? 0;
  return listOf(answer).map((row) => ({
    startsOn: typeof row.starts_on === 'string' ? row.starts_on : '',
    regularPosters: count(row.regular_posters),
    weeklyPosters: count(row.weekly_posters),
    newcomers: count(row.newcomers),
    newcomersPublished: count(row.newcomers_published),
    firstPieces: count(row.first_pieces),
    secondPieces: count(row.second_pieces),
    firstPiecesDue: count(row.first_pieces_due),
    firstPiecesAnswered: count(row.first_pieces_answered),
  }));
}

/**
 * Reads the last 26 weeks.
 *
 * @param client - the shared Supabase client
 * @returns the weeks, oldest first; empty before the first nightly count
 * Errors: throws MarchNumbersError('not_allowed') for anyone but the owner and admins (42501),
 *   'unreachable' for anything else.
 */
export async function fetchPostingWeeks(client: AppSupabaseClient): Promise<PostingWeek[]> {
  const { data, error } = await client.rpc('admin_posting_numbers', { weeks: 26 });
  if (error !== null) {
    throw new MarchNumbersError(error.code === '42501' ? 'not_allowed' : 'unreachable');
  }
  return postingWeeksFromAnswer(data);
}
