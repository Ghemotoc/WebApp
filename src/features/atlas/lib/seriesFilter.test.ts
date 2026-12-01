/**
 * Tests for the series filter on a book's Atlas lists (story PREMIUM-2b, board E42).
 */
import { describe, expect, it } from 'vitest';

import { countBySeries, filterBySeries } from './seriesFilter';

const items = [
  { name: 'Mara', fromSeries: true },
  { name: 'Vlad', fromSeries: false },
  { name: 'Teo', fromSeries: true },
];

describe('the series filter', () => {
  it('shows everyone in the book by default, in order', () => {
    expect(filterBySeries(items, 'all').map((item) => item.name)).toEqual(['Mara', 'Vlad', 'Teo']);
  });

  it('shows only the series items when asked', () => {
    expect(filterBySeries(items, 'fromSeries').map((item) => item.name)).toEqual(['Mara', 'Teo']);
  });

  it('shows only the book’s own items when asked', () => {
    expect(filterBySeries(items, 'bookOnly').map((item) => item.name)).toEqual(['Vlad']);
  });

  it('counts the series items and the book’s own', () => {
    expect(countBySeries(items)).toEqual({ total: 3, fromSeries: 2, own: 1 });
  });
});
