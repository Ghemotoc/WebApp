/**
 * Unit tests for the rule that a book shows once on a page (S1-E20-05): what a row leaves out, when
 * it waits for the rows above it and when it hides.
 */
import { describe, expect, it } from 'vitest';

import { booksAbove, withoutShown } from './booksOnce';

/** Books named by their IDs. */
function books(...ids: string[]) {
  return ids.map((id) => ({ id }));
}

describe('what stands above a row', () => {
  it('is every book of the higher rows, and no book of a lower one', () => {
    const above = booksAbove({ 0: ['a', 'b'], 100: ['c'], 200: ['d'], 1000: ['e'] }, 200);
    expect([...above.shownIds].sort()).toEqual(['a', 'b', 'c']);
    expect(above.isWaiting).toBe(false);
  });

  it('isn’t known while a higher row is loading or waiting', () => {
    expect(booksAbove({ 0: 'loading', 1: [] }, 1).isWaiting).toBe(true);
    expect(booksAbove({ 0: 'waiting', 1: [] }, 1).isWaiting).toBe(true);
  });

  it('doesn’t count a row that came too late, nor wait for it', () => {
    const above = booksAbove({ 0: 'late', 1: ['a'] }, 2);
    expect(above.isWaiting).toBe(false);
    expect([...above.shownIds]).toEqual(['a']);
  });

  it('doesn’t wait for a row below', () => {
    expect(booksAbove({ 0: ['a'], 1: 'loading' }, 1).isWaiting).toBe(false);
  });
});

describe('the books left for a row', () => {
  it('are those that no higher row shows, in the row’s own order', () => {
    const left = withoutShown(books('g', 'a', 'f', 'b', 'e', 'd', 'c'), new Set(['a', 'b']));
    expect(left.map((book) => book.id)).toEqual(['g', 'f', 'e', 'd', 'c']);
  });

  it('are none when fewer than five would be left', () => {
    expect(withoutShown(books('a', 'b', 'c', 'd', 'e'), new Set(['a']))).toEqual([]);
  });

  it('are all of them, however few, when nothing is left out', () => {
    expect(withoutShown(books('a', 'b'), new Set(['c']))).toHaveLength(2);
  });
});
