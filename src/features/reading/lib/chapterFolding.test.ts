/**
 * Tests for chapterFolding (NEWLOOK-5a, board B01): the first two and last three chapters show,
 * the reader's chapter always shows, and a single chapter never folds.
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
    expect(chapterFolds(codes(6), null)).toEqual([]);
  });

  it('folds nothing in a short story', () => {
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
