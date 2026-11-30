/** Tests for the order of books on "Make a series" (story PREMIUM-2a, board E39). */
import { describe, expect, it } from 'vitest';

import { moveSeriesBook, toggleSeriesBook } from './seriesOrder';

describe('the order of books in a new series', () => {
  it('a ticked story joins at the end', () => {
    expect(toggleSeriesBook(['a'], 'b')).toEqual(['a', 'b']);
  });

  it('unticking a story takes it out and closes the gap', () => {
    expect(toggleSeriesBook(['a', 'b', 'c'], 'b')).toEqual(['a', 'c']);
  });

  it('Earlier swaps a book with the one before it', () => {
    expect(moveSeriesBook(['a', 'b', 'c'], 'c', 'earlier')).toEqual(['a', 'c', 'b']);
  });

  it('Later swaps a book with the one after it', () => {
    expect(moveSeriesBook(['a', 'b', 'c'], 'a', 'later')).toEqual(['b', 'a', 'c']);
  });

  it('nothing moves past either end, nor a story that is not ticked', () => {
    expect(moveSeriesBook(['a', 'b'], 'a', 'earlier')).toEqual(['a', 'b']);
    expect(moveSeriesBook(['a', 'b'], 'b', 'later')).toEqual(['a', 'b']);
    expect(moveSeriesBook(['a', 'b'], 'x', 'later')).toEqual(['a', 'b']);
  });
});
