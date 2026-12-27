/**
 * Gets a book's plan ready for the PDF and says whether it can be one (story S1-E5-31).
 *
 * Two things stop a PDF: a letter that no font here draws (Chinese and Japanese among them, for
 * now), and a book so long that the browser would stand still for minutes. The EPUB has neither
 * limit, so the reader is told in one line and offered the EPUB.
 * Who calls it: the download dialog and bookFileToPdf(). What it calls: cleanPdfText() and
 * pdfFonts.ts.
 */
import type { BookFilePlan } from '../bookFileTypes';
import { cleanPdfText } from './cleanPdfText';
import { fontInBook, fontOfLetter, hasOwnScript, type PdfFontName } from './pdfFonts';

/**
 * The most letters a PDF takes; a longer book is an EPUB, or one chapter at a time. Measured in
 * Chromium on 27 December 2026: War and Peace (3.2 million letters) took 8 seconds and 600 MB, so
 * about a minute on a slow phone.
 */
export const pdfLetterLimit = 4_000_000;
/** The same for Arabic script: its joined letters take 10 seconds for this many. */
export const pdfArabicLetterLimit = 250_000;
/** And for Hebrew, Thaana and Thai, whose lines are broken here: 7 seconds. */
export const pdfMeasuredLetterLimit = 1_000_000;

/** The limits that differ from the usual one, by the book's font. */
const limitsByFont: Partial<Record<PdfFontName, number>> = {
  'BookArabic-400': pdfArabicLetterLimit,
  'NotoSerifHebrew-400': pdfMeasuredLetterLimit,
  'NotoSansThaana-400': pdfMeasuredLetterLimit,
  'Sarabun-400': pdfMeasuredLetterLimit,
};

/** A plan with clean words, ready to draw. */
export interface PdfPlan {
  plan: BookFilePlan;
  /** The font of most of the book's letters. */
  mainFont: PdfFontName;
  /** Every font the book needs. */
  fonts: PdfFontName[];
}

/** The plan ready to draw, or why the book can't be a PDF. */
export type PdfPlanAnswer =
  { canBePdf: true; pdf: PdfPlan } | { canBePdf: false; reason: 'letters' | 'length' };

/** The parts of a plan that aren't words. */
const notWords: ReadonlySet<string> = new Set(['kind', 'link', 'url']);

/**
 * The same plan with every word cleaned, and each word handed to a counter.
 *
 * @param value - the plan's pages, or any part of them
 * @param onWords - called with each clean text
 * @returns a copy with clean words
 */
function cleanWords<Value>(value: Value, onWords: (words: string) => void): Value {
  if (typeof value === 'string') {
    const words = cleanPdfText(value);
    onWords(words);
    return words as Value;
  }
  if (Array.isArray(value)) {
    return value.map((item: unknown) => cleanWords(item, onWords)) as Value;
  }
  if (typeof value !== 'object' || value === null) return value;
  const entries = Object.entries(value).map(([name, part]: [string, unknown]) => [
    name,
    // An address is an object only on the last page, where its words need cleaning too.
    notWords.has(name) && typeof part === 'string' ? part : cleanWords(part, onWords),
  ]);
  return Object.fromEntries(entries) as Value;
}

/** Adds the letters of some words to a count. */
function countLetters(words: string, counts: Map<string, number>): void {
  for (const letter of words) counts.set(letter, (counts.get(letter) ?? 0) + 1);
}

/** The font that draws most of the book's letters; spaces and signs don't count. */
function mostUsedFont(counts: Map<string, number>): PdfFontName {
  const lettersByFont = new Map<PdfFontName, number>();
  for (const [letter, times] of counts) {
    const font = hasOwnScript(letter) ? fontOfLetter(letter) : null;
    if (font !== null) lettersByFont.set(font, (lettersByFont.get(font) ?? 0) + times);
  }
  const [first] = [...lettersByFont].sort(([, one], [, other]) => other - one);
  return first?.[0] ?? 'Literata';
}

/**
 * Cleans the plan's words and finds their fonts.
 *
 * @param plan - the book's plan
 * @returns the plan ready to draw, or why it can't be a PDF
 */
export function planForPdf(plan: BookFilePlan): PdfPlanAnswer {
  // Step 1: clean every word and count the letters on the way.
  // The chapters have a count of their own: a short poem in Hindi is still a Hindi book, although
  // the pages around it hold more English letters.
  const counts = new Map<string, number>();
  const chapterCounts = new Map<string, number>();
  const pages = plan.pages.map((page) =>
    cleanWords(page, (words) => {
      countLetters(words, counts);
      if (page.kind === 'chapter') countLetters(words, chapterCounts);
    }),
  );
  // Step 2: a font for each letter that stands in the book.
  const mainFont = mostUsedFont(chapterCounts);
  const fonts = new Set<PdfFontName>(['Literata']);
  for (const letter of counts.keys()) {
    if (letter === '\n') continue;
    const font = fontInBook(letter, mainFont);
    if (font === null) return { canBePdf: false, reason: 'letters' };
    fonts.add(font);
  }
  // Step 3: the length, with a lower limit for the scripts that take longer.
  const total = [...counts.values()].reduce((sum, times) => sum + times, 0);
  if (total > (limitsByFont[mainFont] ?? pdfLetterLimit))
    return { canBePdf: false, reason: 'length' };
  return { canBePdf: true, pdf: { plan: { ...plan, pages }, mainFont, fonts: [...fonts] } };
}
