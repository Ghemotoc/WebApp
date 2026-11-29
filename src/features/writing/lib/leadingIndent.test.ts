/**
 * A pasted poem line's leading blanks become the poem's indent: non-breaking spaces, four to a
 * step (tester feedback, 29 Nov 2026; LAYOUTS-4).
 */
import { describe, expect, it } from 'vitest';

import { leadingBlanksAsIndent } from './leadingIndent';

const NBSP = String.fromCharCode(0xa0);

describe('leadingBlanksAsIndent', () => {
  it('makes a tab and an em space one step each, and an en space half a step', () => {
    expect(leadingBlanksAsIndent('\tvers')).toBe(`${NBSP.repeat(4)}vers`);
    expect(leadingBlanksAsIndent(`${String.fromCharCode(0x2003)}vers`)).toBe(
      `${NBSP.repeat(4)}vers`,
    );
    expect(leadingBlanksAsIndent(`${String.fromCharCode(0x2002)}  vers`)).toBe(
      `${NBSP.repeat(4)}vers`,
    );
  });

  it('leaves a line without an indent, and blanks inside a line, as they are', () => {
    expect(leadingBlanksAsIndent('un\tvers')).toBe('un\tvers');
    expect(leadingBlanksAsIndent('')).toBe('');
  });

  it('gives the same text when it is already an indent', () => {
    const indented = `${NBSP.repeat(4)}vers`;
    expect(leadingBlanksAsIndent(indented)).toBe(indented);
  });
});
