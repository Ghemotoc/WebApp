/**
 * Which font draws which letter in a classic's PDF (story S1-E5-31; Bella's font rules of
 * 26 December 2026).
 *
 * No single font has every script, so each letter gets the font of its script, then Literata, then
 * the wide Noto fonts. When none has the letter the book can't be a PDF at all: a box in the middle
 * of a word is worse than no PDF, and the EPUB is always there.
 * The letters come from letterCoverage.json (`npm run fonts:letters`), so nothing is downloaded to
 * find out.
 * Who calls it: planForPdf(), pdfText.ts and measuredLines.ts. What it calls: nothing.
 */
import letterCoverage from './letterCoverage.json';

/** A font family in the PDF. Literata also has bold and italic; the others have one form. */
export type PdfFontName =
  | Exclude<keyof typeof letterCoverage, 'Literata-400' | 'Literata-600' | 'Literata-Italic-400'>
  | 'Literata';

/** A font file: its name in the fonts folder, without ".ttf". */
export type PdfFontFile = keyof typeof letterCoverage;

/** The fonts every script falls back on, in order. */
const wideFonts: PdfFontName[] = ['Literata', 'NotoSerif-400', 'NotoSansSymbols2-400'];

/** The font of each script that Literata doesn't draw. */
const fontsByScript: [RegExp, PdfFontName][] = [
  [/\p{Script=Arabic}/u, 'BookArabic-400'],
  [/\p{Script=Hebrew}/u, 'NotoSerifHebrew-400'],
  [/\p{Script=Thaana}/u, 'NotoSansThaana-400'],
  [/\p{Script=Devanagari}/u, 'NotoSerifDevanagari-400'],
  [/\p{Script=Bengali}/u, 'NotoSerifBengaliFix-400'],
  [/\p{Script=Gujarati}/u, 'NotoSerifGujarati-400'],
  [/\p{Script=Gurmukhi}/u, 'TiroGurmukhi-400'],
  [/\p{Script=Oriya}/u, 'NotoSansOriya-400'],
  [/\p{Script=Tamil}/u, 'TiroTamil-400'],
  [/\p{Script=Telugu}/u, 'TiroTelugu-400'],
  [/\p{Script=Kannada}/u, 'TiroKannada-400'],
  [/\p{Script=Malayalam}/u, 'Manjari-400'],
  [/\p{Script=Sinhala}/u, 'NotoSerifSinhala-400'],
  [/\p{Script=Thai}/u, 'Sarabun-400'],
  [/\p{Script=Armenian}/u, 'NotoSerifArmenian-400'],
  [/\p{Script=Georgian}/u, 'NotoSerifGeorgian-400'],
  [/\p{Script=Ethiopic}/u, 'NotoSerifEthiopic-400'],
  [/\p{Script=Tibetan}/u, 'NotoSerifTibetan-400'],
  [/\p{Script=Gothic}/u, 'NotoSansGothic-400'],
];

/**
 * How far the lines stand apart, as a part of the font's own line height. The fonts differ much:
 * Tibetan's own height is three times its letters, the Tiro fonts leave no room at all.
 */
const lineHeights: Partial<Record<PdfFontName, number>> = {
  'BookArabic-400': 0.95,
  'NotoSansThaana-400': 1.2,
  'NotoSerifHebrew-400': 1.4,
  'NotoSerifTibetan-400': 0.75,
  'NotoSerifBengaliFix-400': 1.1,
  'TiroGurmukhi-400': 1.4,
  'TiroTamil-400': 1.25,
  'TiroTelugu-400': 1,
  'TiroKannada-400': 1,
  'Manjari-400': 1.6,
  'Sarabun-400': 1.4,
  Literata: 1.15,
};

/** The line height of a font that isn't in the list. */
const usualLineHeight = 1.25;

/** Marks, joiners and spaces, which stay in the font of the letter before them. */
const followsLetterBefore = /[\p{M}\u200c\u200d\s]/u;
/** Letters of no script of their own: spaces, digits, punctuation. */
const belongsToNoScript = /[\p{Script=Common}\p{Script=Inherited}]/u;

/** The files of one family. Literata's bold also serves as its bold italic. */
export function filesOfFont(font: PdfFontName): PdfFontFile[] {
  return font === 'Literata' ? ['Literata-400', 'Literata-600', 'Literata-Italic-400'] : [font];
}

/** The file that draws a run: the family's bold or italic where it has one. */
export function fileOfRun(font: PdfFontName, isBold: boolean, isItalic: boolean): PdfFontFile {
  if (font !== 'Literata') return font;
  if (isBold) return 'Literata-600';
  return isItalic ? 'Literata-Italic-400' : 'Literata-400';
}

/** Ranges already read from the list, by file. */
const readRanges = new Map<PdfFontFile, [number, number][]>();

/** The letter ranges of a font file, as numbers. */
function rangesOf(file: PdfFontFile): [number, number][] {
  const known = readRanges.get(file);
  if (known !== undefined) return known;
  const ranges = letterCoverage[file].split(' ').map((range): [number, number] => {
    const [first = '', last = first] = range.split('-');
    return [Number.parseInt(first, 36), Number.parseInt(last, 36)];
  });
  readRanges.set(file, ranges);
  return ranges;
}

/** Whether a font has a letter. Literata's three files hold the same letters. */
function hasLetter(font: PdfFontName, letter: string): boolean {
  const number = letter.codePointAt(0) ?? 0;
  const file = fileOfRun(font, false, false);
  return rangesOf(file).some(([first, last]) => number >= first && number <= last);
}

/** The font for a letter when nothing around it matters, or null when no font has it. */
function findFont(letter: string): PdfFontName | null {
  const ownFont = fontsByScript.find(([script]) => script.test(letter))?.[1];
  // Last, every other script's font: a sign such as the Hindi full stop belongs to no script.
  const scriptFonts = fontsByScript.map(([, font]) => font);
  const fonts = [...(ownFont === undefined ? [] : [ownFont]), ...wideFonts, ...scriptFonts];
  return fonts.find((font) => hasLetter(font, letter)) ?? null;
}

/** What findFont() answered before; a long book asks for the same hundred letters again. */
const foundFonts = new Map<string, PdfFontName | null>();

/**
 * The font for a letter on its own.
 *
 * @param letter - one letter
 * @returns the font, or null when no font has it
 */
export function fontOfLetter(letter: string): PdfFontName | null {
  const known = foundFonts.get(letter);
  if (known !== undefined) return known;
  const found = findFont(letter);
  foundFonts.set(letter, found);
  return found;
}

/** Whether a letter belongs to a script, rather than being a digit, a space or a sign. */
export function hasOwnScript(letter: string): boolean {
  return !belongsToNoScript.test(letter);
}

/** How far apart a book's lines stand. */
export function lineHeightOf(font: PdfFontName): number {
  return lineHeights[font] ?? usualLineHeight;
}

/** A piece of text in one font. */
export interface TextInFont {
  text: string;
  font: PdfFontName;
}

/**
 * The font for a letter in one book: digits and signs take the book's own font where it has them.
 *
 * @param letter - one letter
 * @param mainFont - the font of most of the book
 * @returns the font, or null when no font has the letter
 */
export function fontInBook(letter: string, mainFont: PdfFontName): PdfFontName | null {
  if (!hasOwnScript(letter) && hasLetter(mainFont, letter)) return mainFont;
  return fontOfLetter(letter);
}

/** The font for a letter beside another: marks and spaces stay with the letter before them. */
function fontBeside(letter: string, before: PdfFontName | null, mainFont: PdfFontName) {
  if (before !== null && followsLetterBefore.test(letter) && hasLetter(before, letter)) {
    return before;
  }
  return fontInBook(letter, mainFont) ?? mainFont;
}

/**
 * Splits text wherever the font changes.
 *
 * @param text - clean text whose letters all have a font
 * @param mainFont - the font of most of the book
 * @returns the pieces in order
 */
export function splitByFont(text: string, mainFont: PdfFontName): TextInFont[] {
  const pieces: TextInFont[] = [];
  let before: PdfFontName | null = null;
  for (const letter of text) {
    const font = fontBeside(letter, before, mainFont);
    const last = pieces.at(-1);
    if (last?.font === font) last.text += letter;
    else pieces.push({ text: letter, font });
    before = font;
  }
  return pieces;
}
