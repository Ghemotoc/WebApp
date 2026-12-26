/** Tests for a story list's page numbers (S1-E5-35). */
import { describe, expect, it } from 'vitest';

import { lastPageOf, pageAddress, pageFromSearch, shownPages, storiesBefore } from './pageNumbers';

describe('the page numbers of a story list', () => {
  it.each([
    ['', 1],
    ['page=3', 3],
    ['page=0', 1],
    ['page=-2', 1],
    ['page=many', 1],
    ['page=9999', 1],
    ['ref=mail&page=4', 4],
    ['genre=fantasy&page=2', null],
    ['sort=newest', null],
  ])('read "%s" as page %s', (query, page) => {
    expect(pageFromSearch(new URLSearchParams(query))).toBe(page);
  });

  it('count the stories before a page', () => {
    expect([null, 1, 2, 11].map(storiesBefore)).toEqual([0, 0, 20, 200]);
  });

  it('end where the stories end', () => {
    expect([0, 20, 21, 24_094].map(lastPageOf)).toEqual([1, 1, 2, 1205]);
  });

  it('show the first, the last and those 1, 2, 10 and 100 away', () => {
    expect(shownPages(1, 1)).toEqual([]);
    expect(shownPages(2, 3)).toEqual([1, 2, 3]);
    expect(shownPages(1, 1205)).toEqual([1, 2, 3, 11, 101, 1205]);
  });

  it('lead from the first page to any other in fewer than twenty steps', () => {
    // A crawler follows the links page by page, so the way to the farthest one must stay short.
    const last = 1205;
    const steps = new Map([[1, 0]]);
    for (const page of steps.keys()) {
      for (const next of shownPages(page, last)) {
        if (!steps.has(next)) steps.set(next, (steps.get(page) ?? 0) + 1);
      }
    }
    expect(steps.size).toBe(last);
    expect(Math.max(...steps.values())).toBeLessThan(20);
  });

  it("give the first page the list's own address", () => {
    expect(pageAddress('/discover/c/poetry', 1)).toBe('/discover/c/poetry');
    expect(pageAddress('/discover/c/poetry', 2)).toBe('/discover/c/poetry?page=2');
  });
});
