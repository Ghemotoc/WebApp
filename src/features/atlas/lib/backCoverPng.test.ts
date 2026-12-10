/**
 * Tests for wrapLines in backCoverPng.ts (board E32, NEWLOOK-8b: the back cover's Download PNG).
 * A fake measure counts characters, so the tests read in plain widths.
 */
import { describe, expect, it } from 'vitest';

import { wrapLines } from './backCoverPng';

const byCharacters = (piece: string) => piece.length;

describe('wrapLines', () => {
  it('keeps words together on a line until the next one would not fit', () => {
    expect(wrapLines('Every Thursday Mara counts', 14, byCharacters)).toEqual([
      'Every Thursday',
      'Mara counts',
    ]);
  });

  it('starts a new line where the writer typed one', () => {
    expect(wrapLines('One line\nAnother', 40, byCharacters)).toEqual(['One line', 'Another']);
  });

  it('gives a word wider than the room a line of its own instead of cutting it', () => {
    expect(wrapLines('a Supercalifragilistic b', 6, byCharacters)).toEqual([
      'a',
      'Supercalifragilistic',
      'b',
    ]);
  });

  it('draws nothing for empty text or spaces alone', () => {
    expect(wrapLines('', 10, byCharacters)).toEqual([]);
    expect(wrapLines('   ', 10, byCharacters)).toEqual([]);
  });
});
