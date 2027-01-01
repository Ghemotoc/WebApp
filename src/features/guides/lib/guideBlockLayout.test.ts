/**
 * Tests for how the length of the words chooses a block's layout (story S1-E11-126).
 */
import { describe, expect, it } from 'vitest';

import { areRowsInPairs, isLineFlat, sceneColumns } from './guideBlockLayout';

/** A text of so many letters. */
const letters = (count: number) => 'a'.repeat(count);

describe('guideBlockLayout', () => {
  it('lays a line in time flat with two to four short points', () => {
    const points = (count: number, length: number) =>
      Array.from({ length: count }, () => ({ line: letters(length) }));
    expect(isLineFlat(points(1, 10))).toBe(false);
    expect(isLineFlat(points(4, 60))).toBe(true);
    expect(isLineFlat(points(4, 61))).toBe(false);
    expect(isLineFlat(points(5, 10))).toBe(false);
  });

  it('puts two scenes side by side until one is longer than 700 letters', () => {
    expect(sceneColumns([{ scene: letters(700) }, { scene: 'b' }])).toBe(2);
    expect(sceneColumns([{ scene: letters(701) }, { scene: 'b' }])).toBe(1);
  });

  it('puts three scenes in a row only when each is short', () => {
    expect(sceneColumns([1, 2, 3].map(() => ({ scene: letters(120) })))).toBe(3);
    expect(sceneColumns([1, 2, 3].map(() => ({ scene: letters(121) })))).toBe(1);
  });

  it('pairs the rows of a card until one is long or holds a list', () => {
    expect(areRowsInPairs([{ text: letters(160) }])).toBe(true);
    expect(areRowsInPairs([{ text: letters(161) }])).toBe(false);
    expect(areRowsInPairs([{ text: 'Two:\n- a\n- b' }])).toBe(false);
  });
});
