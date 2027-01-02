/** Tests for the writer's picks in "Guess the title" (S1-E11-114): never more than three. */
import { describe, expect, it } from 'vitest';

import { togglePick } from './picks';

const paragraph = (paragraphKey: string, chapterCode = 'aaaa1111') => ({
  chapterCode,
  paragraphKey,
  passage: `Words of ${paragraphKey}.`,
});

describe('togglePick', () => {
  it('picks a paragraph and takes it out again on a second press', () => {
    const picked = togglePick([], paragraph('one'));
    expect(picked).toEqual([paragraph('one')]);
    expect(togglePick(picked, paragraph('one'))).toEqual([]);
  });

  it('never picks a fourth paragraph', () => {
    const three = ['one', 'two', 'three'].map((key) => paragraph(key));
    expect(togglePick(three, paragraph('four'))).toBe(three);
  });

  it('tells the same words in two chapters apart', () => {
    const picked = togglePick([paragraph('one')], paragraph('one', 'bbbb2222'));
    expect(picked).toHaveLength(2);
  });
});
