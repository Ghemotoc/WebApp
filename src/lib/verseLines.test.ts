/**
 * Tests for reading a passage's stanzas and lines (verseLines.ts, story S1-E5-20).
 */
import { describe, expect, it } from 'vitest';

import { isVerse, stanzasOf } from './verseLines';

describe('stanzasOf', () => {
  it('gives each line of a poem on its own and starts a stanza at an empty line', () => {
    const stanzas = stanzasOf('First line\nSecond line\n\nThird line');
    expect(stanzas.map((stanza) => stanza.map((line) => line.words))).toEqual([
      ['First line', 'Second line'],
      ['Third line'],
    ]);
  });

  it('turns the spaces a line starts with into indent steps, four at most', () => {
    const lines = stanzasOf(`Out\n${'\u00a0'.repeat(4)}In\n${'\u00a0'.repeat(40)}Far in`)[0];
    expect(lines?.map((line) => line.indentSteps)).toEqual([0, 1, 4]);
    expect(lines?.[1]?.words).toBe('In');
  });

  it('keeps prose as one line', () => {
    expect(stanzasOf('One paragraph of prose.')).toEqual([
      [{ words: 'One paragraph of prose.', indentSteps: 0 }],
    ]);
  });
});

describe('isVerse', () => {
  it('is true only when the passage has a line break', () => {
    expect(isVerse('One line\nand another')).toBe(true);
    expect(isVerse('Prose with a line break at the end\n')).toBe(false);
  });
});
