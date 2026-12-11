/**
 * Tests for reading the staff search measures (SEARCH-2e).
 */
import { describe, expect, it } from 'vitest';

import { percentOf, searchWeeksFromAnswer } from './searchMeasures';

describe('searchWeeksFromAnswer', () => {
  it('reads each week and leaves out one without a start date', () => {
    const weeks = searchWeeksFromAnswer([
      {
        week_start: '2026-12-07',
        searches: 40,
        found_nothing: 6,
        with_correction: 3,
        with_filters: 9,
      },
      { searches: 2 },
    ]);
    expect(weeks).toEqual([
      { weekStart: '2026-12-07', searches: 40, foundNothing: 6, withCorrection: 3, withFilters: 9 },
    ]);
  });

  it('reads an empty answer as no weeks', () => {
    expect(searchWeeksFromAnswer(null)).toEqual([]);
  });
});

describe('percentOf', () => {
  it('rounds the share to a whole percentage', () => {
    expect(percentOf(6, 40)).toBe(15);
    expect(percentOf(1, 3)).toBe(33);
  });

  it('gives nothing when there is nothing to divide', () => {
    expect(percentOf(0, 0)).toBeNull();
  });
});
