/**
 * Tests for the web addresses in a message from the team (story S1-E10-41).
 */
import { describe, expect, it } from 'vitest';

import { splitLinks } from './splitLinks';

describe('the web addresses in a message', () => {
  it('leaves the full stop after an address out of the link', () => {
    const parts = splitLinks('Look here: https://example.org/lines/. Show somebody.');
    expect(parts.filter((part) => part.isLink).map((part) => part.text)).toEqual([
      'https://example.org/lines/',
    ]);
  });

  it('keeps every letter of the message', () => {
    const words = 'https://a.example and\nhttps://b.example, then more';
    expect(
      splitLinks(words)
        .map((part) => part.text)
        .join(''),
    ).toBe(words);
  });

  it('makes no link of other addresses', () => {
    const parts = splitLinks('javascript:alert(1) http://a.example');
    expect(parts.some((part) => part.isLink)).toBe(false);
  });
});
