/**
 * Tests for the data cache's retry rule (story S1-E2-QA; Robert's staging check, 17 Oct 2026) and
 * for the one gentle retry after a database timeout (S1-E5-41).
 */
import { describe, expect, it } from 'vitest';

import { isRefusal, pauseBeforeRetry, refusalCause, shouldRetryQuery } from './query-retry';

/** An error as an api/ function throws it after a failed Supabase response. */
function apiError(status: number, code?: string): Error {
  return new Error('Could not read the legal document.', { cause: refusalCause(status, { code }) });
}

describe('shouldRetryQuery', () => {
  it('does not retry a 401 or a 403, because asking again gets the same refusal', () => {
    expect(shouldRetryQuery(0, apiError(401, '42501'))).toBe(false);
    expect(shouldRetryQuery(0, apiError(403))).toBe(false);
  });

  it('does not retry a refusal known only by its database code', () => {
    expect(shouldRetryQuery(0, apiError(0, '42501'))).toBe(false);
    expect(shouldRetryQuery(0, apiError(0, 'PGRST301'))).toBe(false);
  });

  it('retries other failures, such as a dropped connection, up to three times', () => {
    const networkError = new Error('Failed to fetch');
    expect(shouldRetryQuery(0, networkError)).toBe(true);
    expect(shouldRetryQuery(2, apiError(500))).toBe(true);
    expect(shouldRetryQuery(3, networkError)).toBe(false);
  });
});

describe('a read the database stopped because it took too long', () => {
  const timeout = new Error(
    'Could not read the stories: canceling statement due to statement timeout',
  );

  it('is asked again once, not three times', () => {
    expect(shouldRetryQuery(0, timeout)).toBe(true);
    expect(shouldRetryQuery(1, timeout)).toBe(false);
  });

  it('is known by its database code too', () => {
    expect(shouldRetryQuery(1, apiError(500, '57014'))).toBe(false);
  });

  it('waits 1 to 2 seconds, not the same time for every reader', () => {
    const pauses = Array.from({ length: 50 }, () => pauseBeforeRetry(0, timeout));
    expect(Math.min(...pauses)).toBeGreaterThanOrEqual(1000);
    expect(Math.max(...pauses)).toBeLessThanOrEqual(2000);
    expect(new Set(pauses).size).toBeGreaterThan(1);
  });

  it('leaves the pauses after other failures as they were: 1, 2 and 4 seconds', () => {
    const networkError = new Error('Failed to fetch');
    expect([0, 1, 2].map((count) => pauseBeforeRetry(count, networkError))).toEqual([
      1000, 2000, 4000,
    ]);
  });
});

describe('isRefusal', () => {
  it('is false for errors without a cause, or with something else as the cause', () => {
    expect(isRefusal(new Error('plain'))).toBe(false);
    expect(isRefusal(new Error('text cause', { cause: 'no' }))).toBe(false);
    expect(isRefusal('not an error')).toBe(false);
  });
});
