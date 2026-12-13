/**
 * Tests for the kept sketch card's opening (13 Dec 2026: a poem kept from the home page holds its
 * first stanza with Markdown line breaks and italics).
 * Proves: Markdown line breaks become plain new lines and italic marks come off, words kept.
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import { readableOpening } from './readableOpening';

describe('readableOpening', () => {
  it('shows a poem stanza line by line, without Markdown marks', () => {
    expect(readableOpening('Rain on the glass,  \n*the kettle still warm.*')).toBe(
      'Rain on the glass,\nthe kettle still warm.',
    );
  });

  it('keeps plain prose as it is', () => {
    expect(readableOpening('The lift stopped at floor seven.')).toBe(
      'The lift stopped at floor seven.',
    );
  });

  it('takes underscores off only around words, not inside them', () => {
    expect(readableOpening('a _quiet_ snake_case word')).toBe('a quiet snake_case word');
  });
});
