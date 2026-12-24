/**
 * Tests for the spelling check of the English texts (story S1-E18-19).
 * Proves that an old spelling in src/locales/en fails the check, and that names, addresses and
 * words that only look British don't. The locale files themselves are checked in
 * scripts/check-i18n-keys.test.ts.
 */
import { describe, expect, it } from 'vitest';

import { findBritishSpellings } from './check-american-spelling';

/** The problems of one text. */
function problemsOf(text: string): string[] {
  return findBritishSpellings('writing', new Map([['cover.label', text]]));
}

describe('the American spelling check', () => {
  it.each(['Pick a colour', 'Favourites', 'Cosy stories', 'Organise shelves', 'Tick every reason'])(
    'reports "%s"',
    (text) => {
      expect(problemsOf(text)).toHaveLength(1);
    },
  );

  it('says where the word is and what to write instead', () => {
    expect(problemsOf('Night grey')).toEqual([
      'writing.json: "cover.label" says "grey"; the site uses American spelling (gray)',
    ]);
  });

  it.each([
    'Pick a color',
    'A surprise ticket for the programmer',
    'Advise a friend about the organism',
    'Realism and realistic stories',
  ])('accepts "%s"', (text) => {
    expect(problemsOf(text)).toEqual([]);
  });

  it('leaves placeholders and addresses alone', () => {
    expect(
      problemsOf('{{colour}} and [the page](/c/humour) at https://example.com/centre'),
    ).toEqual([]);
  });
});
