/**
 * Unit tests for how many books each row of Read asks for (S1-E20-05).
 */
import { describe, expect, it } from 'vitest';

import { defaultShelfOrder, rowSizeInOrder } from './shelfOrder';

describe('how many books a row of Read asks for', () => {
  it('is 21 for the first row every reader gets, and 50 for the rows under it', () => {
    expect(rowSizeInOrder('popular', defaultShelfOrder)).toBe(21);
    expect(rowSizeInOrder('classics', defaultShelfOrder)).toBe(50);
    expect(rowSizeInOrder('categories', defaultShelfOrder)).toBe(50);
  });

  it('follows the order that staff set', () => {
    const words = ['writers', 'classics', 'popular'];
    expect(rowSizeInOrder('classics', words)).toBe(21);
    expect(rowSizeInOrder('popular', words)).toBe(50);
  });

  it('stays 21 for a member’s own row, wherever it stands', () => {
    expect(rowSizeInOrder('picked', ['popular', 'picked'])).toBe(21);
    expect(rowSizeInOrder('following', defaultShelfOrder)).toBe(21);
  });
});
