/**
 * Tests for long-words (S1-E20-29): which headlines need smaller letters.
 */
import { describe, expect, it } from 'vitest';

import { hasWordOf } from './long-words';

describe('hasWordOf', () => {
  it('finds a word with exactly that many letters', () => {
    expect(hasWordOf('Alle fortellinger', 12)).toBe(true);
    expect(hasWordOf('Alle fortellinger', 13)).toBe(false);
  });

  it("doesn't count a full stop or the space between words", () => {
    expect(hasWordOf('emaranhada.', 11)).toBe(false);
    expect(hasWordOf('Every story starts', 8)).toBe(false);
  });

  it('counts a letter with a mark as one letter, and each side of a hyphen apart', () => {
    expect(hasWordOf('Välkommen', 9)).toBe(true);
    expect(hasWordOf('Asseyez-vous', 9)).toBe(false);
  });

  it('finds nothing in an empty text', () => {
    expect(hasWordOf('', 1)).toBe(false);
  });
});
