/**
 * Tests for earlyMemberOffer (AUDIT-2, OFFER-1): the sign-up line shows until the offer ends on
 * 31 January 2027 (Robert, 12 Dec 2026; it was 31 December 2026).
 */
import { describe, expect, it } from 'vitest';

import { isEarlyMemberOfferOpen } from './earlyMemberOffer';

describe('isEarlyMemberOfferOpen', () => {
  it('is still open on 1 January 2027, after the first end date', () => {
    expect(isEarlyMemberOfferOpen(new Date('2027-01-01T12:00:00+02:00'))).toBe(true);
  });

  it('is open on 31 January 2027 in the evening, Romanian time', () => {
    expect(isEarlyMemberOfferOpen(new Date('2027-01-31T23:59:00+02:00'))).toBe(true);
  });

  it('is closed from midnight on 1 February 2027, Romanian time', () => {
    expect(isEarlyMemberOfferOpen(new Date('2027-02-01T00:00:00+02:00'))).toBe(false);
  });
});
