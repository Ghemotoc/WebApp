/**
 * Tests for the PDF's fonts and lines (story S1-E5-31): the letter list matches the font files,
 * each script gets its font, a book without a font or too long is refused, and right-to-left lines
 * stand in the order the eye sees them.
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import { coverageFile, letterCoverage } from '../../../../scripts/fonts/make-letter-coverage';
import { exampleChapters, exampleFacts, exampleWords } from '../bookFileExample';
import { planBookFile } from '../planBookFile';
import { lineInSeenOrder } from './bidiLine';
import { cleanPdfText } from './cleanPdfText';
import { measuredLines } from './measuredLines';
import { splitByFont } from './pdfFonts';
import { pdfArabicLetterLimit, pdfLetterLimit, planForPdf } from './planForPdf';

/** The example book with one chapter of other words. */
function planWith(markdown: string, title = 'The lamp') {
  const chapters = exampleChapters.slice(0, 1).map((chapter) => ({ ...chapter, markdown }));
  return planForPdf(planBookFile({ ...exampleFacts, title }, chapters, exampleWords));
}

/** A line as one text, from left to right. */
function seenLine(line: string, isRightToLeft: boolean): string {
  const runIndexes = Array<number>(line.length).fill(0);
  return lineInSeenOrder(line, runIndexes, isRightToLeft, 'NotoSerifHebrew-400')
    .map((piece) => piece.text)
    .join('|');
}

describe('the fonts of a PDF', () => {
  it('has a letter list that matches the font files (npm run fonts:letters)', () => {
    expect(JSON.parse(readFileSync(coverageFile, 'utf8'))).toEqual(letterCoverage());
  });

  it('gives each script its font and keeps spaces with the word before them', () => {
    expect(splitByFont('Lamp המנורה, ok', 'Literata')).toEqual([
      { text: 'Lamp ', font: 'Literata' },
      { text: 'המנורה', font: 'NotoSerifHebrew-400' },
      { text: ', ok', font: 'Literata' },
    ]);
  });

  it('loads only the fonts the book needs', () => {
    const answer = planWith('A river. Δ и ș.');
    expect(answer.canBePdf && answer.pdf.fonts).toEqual(['Literata']);
    const hindi = planWith('नदी बहती है। '.repeat(5));
    expect(hindi.canBePdf && hindi.pdf.mainFont).toBe('NotoSerifDevanagari-400');
  });

  it('refuses a book with a letter no font draws, Chinese among them', () => {
    expect(planWith('The word 花 means flower.')).toEqual({ canBePdf: false, reason: 'letters' });
  });

  it('refuses a book over the letter limit, and an Arabic one much sooner', () => {
    expect(planWith('a'.repeat(pdfLetterLimit))).toEqual({ canBePdf: false, reason: 'length' });
    const arabic = 'ن'.repeat(pdfArabicLetterLimit);
    expect(planWith(arabic)).toEqual({ canBePdf: false, reason: 'length' });
    expect(planWith('a'.repeat(pdfArabicLetterLimit)).canBePdf).toBe(true);
  });

  it('cleans letters that would print as an empty box', () => {
    expect(cleanPdfText('so\u00adft\u200b \ufeffword\ufe0f')).toBe('soft word');
    expect(cleanPdfText('\ufefb \u{1D106}la\u{1D107}')).toBe('لا |:la:|');
  });
});

describe('a right-to-left line', () => {
  it('stands with its first word at the right, numbers from the left and brackets turned', () => {
    expect(seenLine('אב 12 גד', true)).toBe(' גד|12|אב ');
    expect(seenLine('אב (גד)', true)).toBe('אב )גד(');
  });

  // The space takes the book's font, the Latin letters their own.
  it('keeps a foreign word inside an English line in its place', () => {
    expect(seenLine('ab אב cd', false)).toBe('ab |אב| |cd');
  });

  it('is filled word by word up to the width', () => {
    // Every letter is one point wide at size 1, so ten letters fit.
    const lines = measuredLines([{ text: 'אבג דהו זחט\nי' }], {
      firstWidth: 10,
      otherWidth: 10,
      fontSize: 1,
      isRightToLeft: true,
      mainFont: 'NotoSerifHebrew-400',
      measure: (text) => text.length,
    });
    const words = lines.map((line) => line.map((piece) => piece.text).join(''));
    expect(words).toEqual(['אבג דהו', 'זחט', 'י']);
  });
});
