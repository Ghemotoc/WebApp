/**
 * Tests for the Story stats periods (story PREMIUM-4; boards D22 and D23).
 */
import { describe, expect, it } from 'vitest';

import { daysOfPeriod, periodBefore, romanianToday } from './statsPeriods';

const noDays = { firstDay: '', lastDay: '' };

describe('Story stats periods', () => {
  it('today is the Romanian date, even late in the evening in London', () => {
    expect(romanianToday(new Date('2026-11-30T22:30:00Z'))).toBe('2026-12-01');
  });

  it('the last 30 days end today and include it', () => {
    expect(daysOfPeriod('30d', '2026-11-30', noDays)).toEqual({
      firstDay: '2026-11-01',
      lastDay: '2026-11-30',
    });
  });

  it('two dates in the wrong order give no period', () => {
    expect(
      daysOfPeriod('twoDates', '2026-11-30', { firstDay: '2026-11-14', lastDay: '2026-11-01' }),
    ).toBeNull();
  });

  it('1 to 14 Nov is compared with the 14 days before', () => {
    expect(periodBefore({ firstDay: '2026-11-01', lastDay: '2026-11-14' })).toEqual({
      firstDay: '2026-10-18',
      lastDay: '2026-10-31',
    });
  });
});
