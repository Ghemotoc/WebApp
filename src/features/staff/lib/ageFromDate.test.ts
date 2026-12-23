/**
 * Tests for the age staff see under a date of birth they type (S1-E2-28).
 */
import { describe, expect, it } from 'vitest';

import { ageFromDate } from './ageFromDate';

const today = { year: 2026, month: 12, day: 23 };

describe('ageFromDate', () => {
  it('gives the age on that day, the birthday included', () => {
    expect(ageFromDate('2008-12-23', today)).toBe(18);
    expect(ageFromDate('2008-12-24', today)).toBe(17);
  });

  it('gives nothing while the date is empty, in the future or not a real day', () => {
    for (const typed of ['', '2030-01-01', '2001-02-31', '0008-12-23'])
      expect(ageFromDate(typed, today)).toBeNull();
  });
});
