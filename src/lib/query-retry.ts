/**
 * When the data cache should try a failed read again (story S1-E2-QA; Robert's staging check,
 * 17 Oct 2026; a slow database gets one more try since S1-E5-41).
 *
 * Why: TanStack Query retries a failed read three times with growing pauses by default, about 7
 * seconds in all. That helps when the network drops for a moment, but a refusal (401 or 403: not
 * allowed, or the sign-in has ended) won't change on a second try, so the reader would wait 7
 * seconds for the same error. Refusals fail at once. A read that the database stopped because it
 * took too long is asked once more, after 1 to 2 seconds: three more tries would add the most work
 * exactly when the database has the most to do. Everything else keeps the default retries.
 * Who calls it: src/app/AppProviders.tsx, as the QueryClient's default retry rule and pause.
 * How errors carry the status: the api/ functions throw `new Error(message, { cause })` with
 * `refusalCause(status, error)` from the Supabase response, and this file reads it back.
 */

/** The HTTP statuses that mean "you may not", which a retry won't change. */
const refusalStatuses = new Set([401, 403]);

/**
 * Postgres and PostgREST codes that mean the same, in case the status is missing: 42501 is
 * "permission denied", PGRST301 to PGRST303 are a missing, invalid or expired sign-in token.
 */
const refusalCodes = new Set(['42501', 'PGRST301', 'PGRST302', 'PGRST303']);

/** How many times a read is tried again after a failure that isn't a refusal (the default). */
const maximumRetries = 3;

/** How many times a read that took the database too long is tried again (S1-E5-41). */
const retriesAfterTimeout = 1;

/** Postgres's code for a question it stopped, here because it took longer than allowed. */
const timeoutCode = '57014';

/** Postgres's words for the same, for the api/ functions that keep only the message. */
const timeoutWords = 'statement timeout';

/** The shortest pause before asking again after a timeout, in milliseconds. */
const shortestPauseAfterTimeout = 1000;

/** The longest random part added to it, so readers who failed together don't ask together again. */
const randomPauseAfterTimeout = 1000;

/** The longest pause between the default retries, in milliseconds (TanStack Query's own). */
const longestDefaultPause = 30_000;

/** What an api/ function keeps from a failed Supabase response. */
export interface RefusalCause {
  status: number;
  code: string | undefined;
}

/**
 * Builds the cause to attach to a thrown error.
 *
 * @param status - the HTTP status of the Supabase response
 * @param error - the Supabase error, for its code
 * @returns the status and code, nothing personal
 */
export function refusalCause(status: number, error: { code?: string }): RefusalCause {
  return { status, code: error.code };
}

/**
 * Whether an error is a refusal, looking at it and at its cause.
 *
 * @param error - whatever the query threw
 * @returns true for a 401 or 403 (or their database codes)
 */
export function isRefusal(error: unknown): boolean {
  if (!(error instanceof Error) || typeof error.cause !== 'object' || error.cause === null) {
    return false;
  }
  // Step 1: read the status and code the api/ function kept, if any.
  const { status, code } = error.cause as Partial<RefusalCause>;
  // Step 2: either one is enough to call it a refusal.
  if (typeof status === 'number' && refusalStatuses.has(status)) return true;
  return typeof code === 'string' && refusalCodes.has(code);
}

/**
 * Whether the database stopped the question because it took too long.
 *
 * @param error - whatever the query threw
 * @returns true for Postgres's timeout, known by its code in the cause or by its words
 */
export function isDatabaseTimeout(error: unknown): boolean {
  if (!(error instanceof Error)) return false;
  // Step 1: most api/ functions keep the database's words in the message.
  if (error.message.includes(timeoutWords)) return true;
  // Step 2: the others keep its code in the cause (refusalCause()).
  if (typeof error.cause !== 'object' || error.cause === null) return false;
  return (error.cause as Partial<RefusalCause>).code === timeoutCode;
}

/**
 * The QueryClient's retry rule.
 *
 * @param failureCount - how many times the read has failed so far
 * @param error - the latest error
 * @returns false for a refusal; after a timeout true once; otherwise true until the read has been
 *   retried three times
 */
export function shouldRetryQuery(failureCount: number, error: unknown): boolean {
  if (isRefusal(error)) return false;
  if (isDatabaseTimeout(error)) return failureCount < retriesAfterTimeout;
  return failureCount < maximumRetries;
}

/**
 * How long the QueryClient waits before it asks again.
 *
 * @param failureCount - how many times the read was already retried (0 before the first retry)
 * @param error - the latest error
 * @returns the pause in milliseconds: 1 to 2 seconds, partly random, after a timeout; otherwise
 *   the default 1, 2 and 4 seconds
 */
export function pauseBeforeRetry(failureCount: number, error: unknown): number {
  if (isDatabaseTimeout(error)) {
    return shortestPauseAfterTimeout + Math.random() * randomPauseAfterTimeout;
  }
  return Math.min(1000 * 2 ** failureCount, longestDefaultPause);
}
