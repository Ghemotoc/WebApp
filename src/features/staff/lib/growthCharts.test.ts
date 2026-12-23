/**
 * Unit tests for the staff growth graphs' pure parts (bundle GROWTH-STATS-1): what each graph
 * draws, its headline, where its marks sit and the country list.
 */
import { describe, expect, it } from 'vitest';

import { growthNumbersFromAnswer, type GrowthPoint } from '../api/growthNumbers';

import {
  barPath,
  barWidth,
  biggestCountries,
  headlineOf,
  markFor,
  placeMarks,
  valueOf,
} from './growthCharts';

/** A point with only the numbers a test cares about. */
function pointWith(numbers: Partial<GrowthPoint>): GrowthPoint {
  return {
    startsOn: '2026-12-01',
    members: 0,
    newMembers: 0,
    works: 0,
    newWorks: 0,
    classics: 0,
    newClassics: 0,
    reads: null,
    active: null,
    writers: 0,
    ...numbers,
  };
}

describe('growthNumbersFromAnswer', () => {
  it('keeps an uncounted number empty instead of calling it 0', () => {
    const numbers = growthNumbersFromAnswer({
      step: 'week',
      points: [{ starts_on: '2026-12-14', members: 3, new_members: 1, reads: null, active: 2 }],
      members_by_country: [{ market: 'RO', count: 3 }],
    });
    expect(numbers.step).toBe('week');
    expect(numbers.points[0]).toMatchObject({ members: 3, newMembers: 1, reads: null, active: 2 });
    expect(numbers.membersByCountry).toEqual([{ market: 'RO', count: 3 }]);
  });
});

describe('what a graph draws', () => {
  it('draws totals as a line and new ones as bars', () => {
    expect(markFor('members', 'total')).toBe('line');
    expect(markFor('members', 'new')).toBe('bars');
    expect(markFor('reads', 'total')).toBe('bars');
    expect(markFor('active', 'new')).toBe('line');
  });

  it('switches members between the total and the new ones, and leaves reads alone', () => {
    const point = pointWith({ members: 9, newMembers: 2, reads: 5 });
    expect(valueOf(point, 'members', 'total')).toBe(9);
    expect(valueOf(point, 'members', 'new')).toBe(2);
    expect(valueOf(point, 'reads', 'new')).toBe(5);
  });

  it('opens with the total and the gain, the sum of reads and the latest active count', () => {
    const points = [
      pointWith({ members: 4, newMembers: 1, reads: 10, active: 3 }),
      pointWith({ members: 9, newMembers: 5, reads: 20, active: null }),
    ];
    expect(headlineOf(points, 'members')).toEqual({ value: 9, gained: 6 });
    expect(headlineOf(points, 'reads')).toEqual({ value: 30, gained: null });
    expect(headlineOf(points, 'active')).toEqual({ value: 3, gained: null });
    expect(headlineOf([pointWith({})], 'active').value).toBeNull();
  });
});

describe('where the marks go', () => {
  it('leaves out a period nothing was counted for, without moving the others', () => {
    const points = [pointWith({}), pointWith({}), pointWith({})];
    const marks = placeMarks(points, [null, 3, 6], 'line', 6);
    expect(marks.map((mark) => mark.x)).toEqual([300, 564]);
    expect(marks[1]?.y).toBe(12);
  });

  it('keeps bars apart and inside the plot', () => {
    expect(barWidth(3)).toBe(24);
    const points = Array.from({ length: 31 }, () => pointWith({}));
    const marks = placeMarks(
      points,
      points.map(() => 1),
      'bars',
      6,
    );
    const gap = (marks[1]?.x ?? 0) - (marks[0]?.x ?? 0) - barWidth(31);
    expect(gap).toBeCloseTo(2);
    expect((marks[0]?.x ?? 0) - barWidth(31) / 2).toBeGreaterThanOrEqual(36);
  });

  it('draws no bar for 0', () => {
    expect(barPath({ point: pointWith({}), value: 0, x: 100, y: 172 }, 10)).toBe('');
  });
});

describe('biggestCountries', () => {
  it('names the biggest and adds up the rest', () => {
    const rows = [
      { market: 'RO', count: 9 },
      { market: 'other', count: 4 },
      { market: 'SE', count: 3 },
      { market: 'DK', count: 1 },
    ];
    expect(biggestCountries(rows, 2)).toEqual([
      { market: 'RO', count: 9 },
      { market: 'SE', count: 3 },
      { market: 'other', count: 5 },
    ]);
    expect(biggestCountries([{ market: 'RO', count: 9 }], 2)).toHaveLength(1);
  });
});
