/**
 * Tests for the quote card's text layout (story S1-E4-07).
 */
import { describe, expect, it } from 'vitest';

import {
  fitPassage,
  layOutPassage,
  paletteBackgrounds,
  purpleBackground,
  quoteFontSize,
  wrapLines,
} from './quoteCard';

/** A fake measure: every character is 10 px wide. */
const tenPerCharacter = (text: string) => Array.from(text).length * 10;

describe('wrapLines', () => {
  it('breaks on spaces so no line is wider than allowed', () => {
    const lines = wrapLines('There was no Ilie there was no name', 120, tenPerCharacter);
    expect(lines).toEqual(['There was no', 'Ilie there', 'was no name']);
    for (const line of lines) expect(tenPerCharacter(line)).toBeLessThanOrEqual(120);
  });

  it('cuts a word that is wider than a whole line', () => {
    expect(wrapLines('abcdefghij', 40, tenPerCharacter)).toEqual(['abcd', 'efgh', 'ij']);
  });

  it('gives no lines for empty text', () => {
    expect(wrapLines('', 100, tenPerCharacter)).toEqual([]);
  });
});

describe('quoteFontSize', () => {
  it('makes shorter quotes bigger', () => {
    expect(quoteFontSize('Scurt.')).toBe(64);
    expect(quoteFontSize('a'.repeat(120))).toBe(52);
    expect(quoteFontSize('a'.repeat(280))).toBe(44);
  });
});

describe('a poem on a quote card (S1-E5-20)', () => {
  it('starts each line on its own line, with an empty line between stanzas', () => {
    const lines = layOutPassage('One line\nTwo\n\nThree', 50, tenPerCharacter);
    expect(lines.map((line) => line.text)).toEqual(['One line', 'Two', '', 'Three']);
    expect(lines.every((line) => line.indent === 0)).toBe(true);
  });

  it('sets the rest of a long line in under itself', () => {
    const lines = layOutPassage(`${'word '.repeat(30)}\nTwo`, 50, tenPerCharacter);
    expect(lines[0]?.indent).toBe(0);
    expect(lines[1]?.indent).toBe(70);
    expect(lines.at(-1)).toEqual({ text: 'Two', indent: 0 });
  });

  it('makes the words smaller until a poem of many lines fits', () => {
    const { size, lines } = fitPassage('One two\n'.repeat(14), () => tenPerCharacter);
    expect(lines).toHaveLength(14);
    expect(lines.length * size * 1.4).toBeLessThanOrEqual(520);
  });

  it('draws prose at the size for its length', () => {
    expect(fitPassage('Scurt.', () => tenPerCharacter)).toEqual({
      size: 64,
      lines: [{ text: 'Scurt.', indent: 0 }],
    });
  });
});

describe('backgrounds', () => {
  it("defaults to the brand purple and offers the board's nine colours", () => {
    expect(purpleBackground.key).toBe('purple');
    expect(paletteBackgrounds.map((background) => background.key)).toEqual([
      'plum',
      'violet',
      'gold',
      'ink',
      'lilac',
      'blush',
      'sky',
      'sage',
      'paper',
    ]);
  });
});
