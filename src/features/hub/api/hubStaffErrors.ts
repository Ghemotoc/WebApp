/**
 * Why a staff change to the Writers' hub's content was refused, in the words the staff page has
 * text for (bundles GAPS-12c and GAPS-12d). Shared by the prompts and the calls for submissions,
 * so both sections report a refusal the same way.
 *
 * Who calls it: api/hubPrompts.ts, api/hubCalls.ts and the staff hooks.
 */

/** The messages the staff page can show. */
export type HubStaffFailure =
  'not_allowed' | 'day_taken' | 'campaign_overlaps' | 'page_unknown' | 'refused' | 'failed';

/** A refused staff change, carrying which message to show. */
export class HubStaffError extends Error {
  readonly failure: HubStaffFailure;

  constructor(failure: HubStaffFailure, message: string) {
    super(message);
    this.failure = failure;
  }
}

/** Which message each SQLSTATE of the database needs; any other one is "failed". */
const failureByCode: Partial<Record<string, HubStaffFailure>> = {
  // Not contest staff.
  '42501': 'not_allowed',
  // Another weekly prompt starts that day.
  '23505': 'day_taken',
  // Another campaign has one of the days (S1-E11-104).
  '23P01': 'campaign_overlaps',
  // The campaign names a page that doesn't exist (S1-E11-104).
  '23503': 'page_unknown',
  // An empty, long or unsafe value.
  '23514': 'refused',
};

/**
 * Turns the database's refusal into the error to throw.
 *
 * @param error - what the call answered: its SQLSTATE and words
 * @returns the error, with the message to show
 */
export function hubStaffErrorFrom(error: { code?: string; message: string }): HubStaffError {
  const failure = failureByCode[error.code ?? ''] ?? 'failed';
  return new HubStaffError(failure, error.message);
}

/**
 * Which message a failed change needs.
 *
 * @param error - what the mutation threw, or null
 * @returns the failure, or null when nothing failed
 */
export function hubStaffFailureOf(error: unknown): HubStaffFailure | null {
  if (error === null || error === undefined) return null;
  return error instanceof HubStaffError ? error.failure : 'failed';
}
