/**
 * Tests for lib/plainSnippet.ts (story S1-E17-36).
 */
import { describe, expect, it } from 'vitest';

import { plainSnippet } from './plainSnippet';

describe('plainSnippet', () => {
  it('a result reads as plain words, without link brackets, bold, heading or list signs', () => {
    expect(plainSnippet('## The town\n**Never** ask [[Mara]] about *it*.')).toBe(
      'The town\nNever ask Mara about it.',
    );
    expect(plainSnippet('- [the map](https://example.com/map)')).toBe('the map');
  });

  it('a bracket the snippet cut in half goes too', () => {
    expect(plainSnippet('ra]] waits for [[Ilie')).toBe('ra waits for Ilie');
  });

  it('a sum and a hyphen inside a line stay as typed', () => {
    expect(plainSnippet('7 * 8 * 9 - more')).toBe('7 * 8 * 9 - more');
  });
});
