/** Tests for the curly quotation marks of the link pictures (quote-marks.ts). */
import { describe, expect, it } from 'vitest';

import { interfaceLanguages } from '../../../src/schemas/interfaceLanguages';

import { fontsHold } from './drawable-signs';
import { withCurlyMarks, withCurlyMarksInside } from './quote-marks';

describe('withCurlyMarks', () => {
  it('makes an apostrophe curly, also after a last s and before a year', () => {
    expect(withCurlyMarks("Don't touch the writers' rights of the '90s", 'en')).toBe('Don’t touch the writers’ rights of the ’90s');
  });

  it('gives each language its own marks', () => {
    expect(withCurlyMarks('Ask "what if"', 'en')).toBe('Ask “what if”');
    expect(withCurlyMarks('"Da"', 'ro')).toBe('„Da”');
    expect(withCurlyMarks('"Ja"', 'de')).toBe('„Ja“');
    expect(withCurlyMarks('"Oui"', 'fr')).toBe('«\u00A0Oui\u00A0»');
  });

  it('keeps an apostrophe inside quoted words, and sets words in single marks', () => {
    expect(withCurlyMarks('What "show, don\'t tell" means', 'en')).toBe('What “show, don’t tell” means');
    expect(withCurlyMarks("The word 'said' stays", 'en')).toBe('The word ‘said’ stays');
  });

  it('leaves curly marks and a mark without a partner alone', () => {
    expect(withCurlyMarks('“Yes” isn’t 12" wide', 'en')).toBe('“Yes” isn’t 12" wide');
  });

  it('uses only marks that the picture’s letters have', () => {
    for (const language of interfaceLanguages) {
      expect(fontsHold(withCurlyMarks('"a" \'b\' c\'d', language)), language).toBe(true);
    }
  });

  it('reaches every text of a piece and changes nothing else', () => {
    const piece = { kind: 'guide', headings: ["Don't stop"], size: 3, mark: null };
    expect(withCurlyMarksInside(piece, 'en')).toEqual({ kind: 'guide', headings: ['Don’t stop'], size: 3, mark: null });
  });
});
