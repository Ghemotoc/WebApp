/**
 * Tests for chapterFolding (S1-E20-13, board R8-StoryPage): a reader with a place sees the first
 * two and last three chapters and their own, a new reader the first eight, and a single chapter
 * never folds.
 */
import { describe, expect, it } from 'vitest';

import { chapterFolds } from './chapterFolding';

/** Codes c1 … cN for a story with that many chapters. */
function codes(count: number): string[] {
  return Array.from({ length: count }, (_, index) => `c${index + 1}`);
}

describe('chapterFolds', () => {
  it('folds chapters 3 to 12 of 15, as board B01 draws it', () => {
    expect(chapterFolds(codes(15), 'c14')).toEqual([{ fromIndex: 2, toIndex: 11 }]);
  });

  it('folds nothing in a story of six chapters, whose middle is one chapter', () => {
    expect(chapterFolds(codes(6), 'c6')).toEqual([]);
  });

  it('shows a new reader the first eight chapters and folds the rest as one', () => {
    expect(chapterFolds(codes(21), null)).toEqual([{ fromIndex: 8, toIndex: 20 }]);
  });

  it('treats a place in a chapter that is gone as no place', () => {
    expect(chapterFolds(codes(21), 'gone')).toEqual([{ fromIndex: 8, toIndex: 20 }]);
  });

  it('folds nothing for a new reader when one chapter at most would be hidden', () => {
    expect(chapterFolds(codes(9), null)).toEqual([]);
    expect(chapterFolds(codes(3), null)).toEqual([]);
  });

  it("splits the fold around the reader's chapter, so it stays in sight", () => {
    expect(chapterFolds(codes(15), 'c7')).toEqual([
      { fromIndex: 2, toIndex: 5 },
      { fromIndex: 7, toIndex: 11 },
    ]);
  });

  it('leaves a single chapter beside the place unfolded', () => {
    expect(chapterFolds(codes(15), 'c4')).toEqual([{ fromIndex: 4, toIndex: 11 }]);
  });
});
