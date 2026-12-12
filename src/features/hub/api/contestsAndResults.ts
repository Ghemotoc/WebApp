/**
 * Contests and results (NEWLOOK-3c, board A03 of the website new look: the "Contests and results"
 * link at the right of the hub's Contests heading, and the class contest row in its list).
 *
 * Who calls it: hooks/useContestResults.ts and hooks/useMyClassContests.ts. What it calls next:
 * the database functions contests_with_results() (finished contests whose results staff
 * published, readable by anyone, as the results already show on each contest's landing page) and
 * my_class_contests() (the competitions running in the caller's own classes, S1-E8-15), both in
 * migration newlook_contests_and_results.
 */
import type { AppSupabaseClient } from '@/lib/supabase';

/** One finished contest with its published results. */
export interface ContestWithResults {
  contestId: string;
  nameRo: string;
  nameEn: string;
  /** The landing page's address part: the contest and its results live at /c/<pageSlug>. */
  pageSlug: string;
  /** When staff published the results (ISO time). */
  resultsPublishedAt: string;
  /** How many entries counted. */
  entryCount: number;
  /** The winner's pen name, or '' when staff named no winner. */
  winnerName: string;
  /** Who sponsored it, or '' when the platform ran it. */
  sponsorName: string;
}

/** One competition running in one of the caller's classes. */
export interface ClassContest {
  /** The class space's address part: the class lives at /spaces/<spaceSlug>. */
  spaceSlug: string;
  className: string;
  contestName: string;
  /** The last day (YYYY-MM-DD, the class's calendar). */
  endsOn: string;
}

/**
 * Reads the contests whose results are published, newest first (at most 50).
 *
 * @param client - the shared Supabase client (signed in or not)
 * @returns the contests
 * @throws Error with the database's message when the read fails
 */
export async function fetchContestsWithResults(
  client: AppSupabaseClient,
): Promise<ContestWithResults[]> {
  // Step 1: ask the database; it keeps only published results on pages that still show.
  const { data, error } = await client.rpc('contests_with_results');
  if (error) throw new Error(error.message);
  // Step 2: the app's camelCase shape.
  return data.map((row) => ({
    contestId: row.contest_id,
    nameRo: row.name_ro,
    nameEn: row.name_en,
    pageSlug: row.page_slug,
    resultsPublishedAt: row.results_published_at,
    entryCount: row.entry_count,
    winnerName: row.winner_name,
    sponsorName: row.sponsor_name,
  }));
}

/**
 * Reads the competitions running now in the classes the caller teaches or belongs to.
 *
 * @param client - the signed-in member's client
 * @returns the competitions, soonest ending first (empty when the caller has no class)
 * @throws Error with the database's message when the read fails
 */
export async function fetchMyClassContests(client: AppSupabaseClient): Promise<ClassContest[]> {
  // Step 1: ask the database; it checks the class membership and hides moderated ones from pupils.
  const { data, error } = await client.rpc('my_class_contests');
  if (error) throw new Error(error.message);
  // Step 2: the app's camelCase shape.
  return data.map((row) => ({
    spaceSlug: row.space_slug,
    className: row.class_name,
    contestName: row.contest_name,
    endsOn: row.ends_on,
  }));
}
