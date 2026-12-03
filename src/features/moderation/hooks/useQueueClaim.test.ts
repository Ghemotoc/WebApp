/**
 * Unit tests for the N key's choice of case (story S1-E11-46). Who runs them: Vitest (npm test).
 */
import { describe, expect, it } from 'vitest';

import type { QueueCase } from '../api/moderationQueue';

import { nextUnclaimedCaseId } from './useQueueClaim';

/** A case with only the fields N looks at; the rest never matter to it. */
function queueCase(id: string, deadlineAt: string, changes: Partial<QueueCase> = {}): QueueCase {
  return {
    id,
    deadlineAt,
    claimedByHandle: null,
    decision: null,
    ...changes,
  } as QueueCase;
}

describe('the next unclaimed case (N)', () => {
  it('is the open case nobody claimed with the earliest deadline', () => {
    const cases = [
      queueCase('later', '2027-01-03T10:00:00Z'),
      queueCase('claimed', '2027-01-01T10:00:00Z', { claimedByHandle: 'moderator' }),
      queueCase('decided', '2027-01-01T09:00:00Z', { decision: 'no_action' }),
      queueCase('sooner', '2027-01-02T10:00:00Z'),
    ];
    expect(nextUnclaimedCaseId(cases)).toBe('sooner');
  });

  it('is nothing when every case is claimed or decided', () => {
    const cases = [queueCase('claimed', '2027-01-01T10:00:00Z', { claimedByHandle: 'admin' })];
    expect(nextUnclaimedCaseId(cases)).toBeNull();
  });
});
