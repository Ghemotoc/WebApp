/**
 * Tests for earlyMemberOffer (AUDIT-2): the sign-up line shows until the offer ends.
 */
import { describe, expect, it } from 'vitest';

import { isEarlyMemberOfferOpen } from './earlyMemberOffer';

describe('isEarlyMemberOfferOpen', () => {
  it('is open on 31 December 2026 in the evening, Romanian time', () => {
    expect(isEarlyMemberOfferOpen(new Date('2026-12-31T23:59:00+02:00'))).toBe(true);
  });

  it('is closed from midnight on 1 January 2027, Romanian time', () => {
    expect(isEarlyMemberOfferOpen(new Date('2027-01-01T00:00:00+02:00'))).toBe(false);
  });
});
