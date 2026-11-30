/**
 * Tests for the Best time to publish grid (story PREMIUM-4; board D22).
 */
import { describe, expect, it } from 'vitest';

import { cellKey, shadeHours, weekdayName } from './hoursGrid';

describe('shadeHours', () => {
  it('the busiest hour takes the top step and is named', () => {
    const shades = shadeHours([
      { weekday: 4, hour: 21, reads: 50 },
      { weekday: 1, hour: 9, reads: 10 },
      { weekday: 2, hour: 3, reads: null },
    ]);
    expect(shades.steps.get(cellKey(4, 21))).toBe(5);
    expect(shades.steps.get(cellKey(1, 9))).toBe(1);
    expect(shades.busiest).toEqual({ weekday: 4, hour: 21, reads: 50 });
  });

  it('an hour with fewer than 5 reads stays unshaded', () => {
    expect(shadeHours([{ weekday: 2, hour: 3, reads: null }]).steps.size).toBe(0);
  });

  it('weekdays run from Monday', () => {
    expect(weekdayName(1, 'en', 'long')).toBe('Monday');
    expect(weekdayName(7, 'en', 'short')).toBe('Sun');
  });
});
