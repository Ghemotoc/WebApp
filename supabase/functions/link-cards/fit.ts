/**
 * The sizing system for the cards' words (board P07 "When the words are longer", canvas Version 50,
 * NEWLOOK-13b; Robert, 11 Dec 2026: titles on one line wherever possible, sized for real words, not
 * hand-fitted examples; the third size step of canvas Version 88, Robert, 12 Dec 2026: "one size
 * bigger, or even 1.5", kit ag.css). Every width is measured with the card fonts' own letter widths
 * (font-widths.ts), not guessed from the number of letters, and every text is split into the lines
 * it will be drawn in, so satori draws exactly what was measured.
 *
 * - A title starts at 108 px (a writer's name at 124, a sentence such as a thread's title or the
 *   home page's headline at 96) and steps down 100 → 96 → 92 → 84 → 76 until it fits one line;
 *   still too long at 76 it takes two balanced lines, never one word alone on the second, and past
 *   two lines it is cut at a word with "…" (Version 88: never under 76 px).
 * - The home page's headline takes one sentence a line ("Read more." / "Write more." / "Talk about
 *   it.", Robert, 12 Dec 2026).
 * - A quote (a classic's opening line) is 96 px in at most two lines, broken at the comma, colon or
 *   semicolon nearest its middle, else balanced; it steps 96 → 86 (two lines) → 76 (three lines),
 *   then is cut at a sentence's end, else at a word with "…".
 * - A line under a title is 44 px, at most two lines, cut at a word with "…".
 * Who calls it: card-parts.ts. What it calls: FONT_WIDTHS in font-widths.ts.
 */
import { FONT_WIDTHS } from './font-widths.ts';

/** The three card fonts, named like their files in fonts/. */
export type CardFont = 'inter-400' | 'inter-600' | 'literata-600';

/**
 * Kerning is left out of the width tables; it moves a line by about 1 %, so every measured width
 * is made 2 % wider to stay on the safe side.
 */
const KERNING_MARGIN = 1.02;

/** A letter the tables don't hold is counted as wide as a capital M: about 0.8 em. */
const UNKNOWN_LETTER_EM = 0.8;

/** Each font's widths by code point, built once from the tables on first use. */
const widthsByFont = new Map<CardFont, { unitsPerEm: number; widths: Map<number, number> }>();

/**
 * One font's letter widths, built from its runs of code points the first time it is asked for.
 *
 * @param font - the font
 * @returns its units per em and widths
 */
function widthsOf(font: CardFont): { unitsPerEm: number; widths: Map<number, number> } {
  const known = widthsByFont.get(font);
  if (known !== undefined) return known;
  const table = FONT_WIDTHS[font];
  if (table === undefined) throw new Error(`No letter widths for the font ${font}`);
  const widths = new Map<number, number>();
  for (const [start, run] of table.ranges) {
    run.forEach((width, offset) => widths.set(start + offset, width));
  }
  const built = { unitsPerEm: table.unitsPerEm, widths };
  widthsByFont.set(font, built);
  return built;
}

/**
 * How wide a text is drawn, in pixels.
 *
 * @param text - the words
 * @param font - the font
 * @param fontSize - the size in pixels
 * @param letterSpacing - the extra space after each letter in pixels (negative tightens)
 * @returns the width
 */
export function textWidth(text: string, font: CardFont, fontSize: number, letterSpacing = 0): number {
  const { unitsPerEm, widths } = widthsOf(font);
  let units = 0;
  let letters = 0;
  for (const letter of text) {
    const width = widths.get(letter.codePointAt(0) ?? 0);
    units += width ?? unitsPerEm * UNKNOWN_LETTER_EM;
    letters += 1;
  }
  const spacing = letters > 1 ? letterSpacing * (letters - 1) : 0;
  return ((units / unitsPerEm) * fontSize + spacing) * KERNING_MARGIN;
}

/** A font, its size and letter spacing: what a line is measured in. */
export interface TextStyle {
  font: CardFont;
  fontSize: number;
  letterSpacing?: number;
}

/**
 * Whether a text fits on one line of a width in a style.
 *
 * @param text - the words
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @returns true when it fits
 */
export function fitsOneLine(text: string, style: TextStyle, width: number): boolean {
  return textWidth(text, style.font, style.fontSize, style.letterSpacing ?? 0) <= width;
}

/**
 * Splits words into lines that each fit the width, filling each line before starting the next.
 * A word wider than the width alone gets a line of its own (the cut step deals with it).
 *
 * @param text - the words
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @returns the lines
 */
export function wrapWords(text: string, style: TextStyle, width: number): string[] {
  const lines: string[] = [];
  let current = '';
  for (const word of text.trim().split(/\s+/u)) {
    const longer = current === '' ? word : `${current} ${word}`;
    if (current !== '' && !fitsOneLine(longer, style, width)) {
      lines.push(current);
      current = word;
    } else {
      current = longer;
    }
  }
  if (current !== '') lines.push(current);
  return lines;
}

/**
 * A line cut at a word so it fits with "…" after it (no comma or stop left before the "…").
 *
 * @param text - the words that start the line
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @returns the cut line
 */
export function cutWithEllipsis(text: string, style: TextStyle, width: number): string {
  const wordsLeft = text.trim().split(/\s+/u);
  while (wordsLeft.length > 1) {
    const line = `${wordsLeft.join(' ').replace(/[\s,;:.·–—-]+$/u, '')}…`;
    if (fitsOneLine(line, style, width)) return line;
    wordsLeft.pop();
  }
  // One word too long even alone: cut it by letters.
  const letters = [...(wordsLeft[0] ?? '')];
  while (letters.length > 1 && !fitsOneLine(`${letters.join('')}…`, style, width)) letters.pop();
  return `${letters.join('')}…`;
}

/**
 * Words in at most a number of lines: wrapped, and the last line cut with "…" when words were left.
 *
 * @param text - the words
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @param maxLines - the most lines
 * @returns the lines
 */
export function clampLines(text: string, style: TextStyle, width: number, maxLines: number): string[] {
  const lines = wrapWords(text, style, width);
  if (lines.length <= maxLines) return lines;
  const kept = lines.slice(0, maxLines - 1);
  const rest = lines.slice(maxLines - 1).join(' ');
  return [...kept, cutWithEllipsis(rest, style, width)];
}

/**
 * Two lines as even as the words allow (CSS text-wrap: balance), never one word alone on the
 * second line when there are three words or more.
 *
 * @param text - the words
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @returns the two lines, or null when no split fits both lines in the width
 */
export function balancedTwoLines(text: string, style: TextStyle, width: number): [string, string] | null {
  const wordList = text.trim().split(/\s+/u);
  if (wordList.length < 2) return null;
  // The second line keeps at least two words when there are three or more.
  const lastBreak = wordList.length >= 3 ? wordList.length - 2 : wordList.length - 1;
  let best: [string, string] | null = null;
  let bestWidest = Number.POSITIVE_INFINITY;
  for (let split = 1; split <= lastBreak; split += 1) {
    const first = wordList.slice(0, split).join(' ');
    const second = wordList.slice(split).join(' ');
    const widest = Math.max(
      textWidth(first, style.font, style.fontSize, style.letterSpacing ?? 0),
      textWidth(second, style.font, style.fontSize, style.letterSpacing ?? 0),
    );
    if (widest <= width && widest < bestWidest) {
      best = [first, second];
      bestWidest = widest;
    }
  }
  return best;
}

/** Lines of words in one size: what a fitted title, quote or line is drawn as. */
export interface FittedLines {
  lines: string[];
  fontSize: number;
  lineHeight: number;
}

/** The title steps from the biggest down (kit ag.css, the third size step, canvas Version 88). */
const TITLE_STEPS: { fontSize: number; lineHeight: number }[] = [
  { fontSize: 124, lineHeight: 128 },
  { fontSize: 108, lineHeight: 112 },
  { fontSize: 100, lineHeight: 104 },
  { fontSize: 96, lineHeight: 100 },
  { fontSize: 92, lineHeight: 98 },
  { fontSize: 84, lineHeight: 90 },
  { fontSize: 76, lineHeight: 82 },
];

/** Where a title's steps start: large (a writer's name), normal, or sentence (a thread, the site). */
export type TitleStart = 'large' | 'normal' | 'sentence';

/** The first step of each start: 124, 108 or 96 px (board .lp-t.xl, .lp-t and .lp-t.m). */
const START_SIZES: Record<TitleStart, number> = { large: 124, normal: 108, sentence: 96 };

/**
 * The sizes a title of a start may take: its first step and every smaller one, down to 76 px.
 *
 * @param start - where the steps start
 * @returns the steps, biggest first
 */
function titleStepsFor(start: TitleStart): { fontSize: number; lineHeight: number }[] {
  const first = START_SIZES[start];
  return TITLE_STEPS.filter((step) => step.fontSize <= first);
}

/** A title's style at a size: Literata 600 with the board's -0.02 em spacing. */
export function titleStyle(fontSize: number): TextStyle {
  return { font: 'literata-600', fontSize, letterSpacing: -0.02 * fontSize };
}

/**
 * A title's size and lines: the biggest step at which it fits one line; else two balanced lines at
 * the smallest step; else two lines cut at a word with "…".
 *
 * @param title - the title
 * @param width - the room in pixels (titles may run over the cat's column)
 * @param start - where its steps start
 * @returns the size and lines
 */
export function fitTitle(title: string, width: number, start: TitleStart = 'normal'): FittedLines {
  const steps = titleStepsFor(start);
  for (const step of steps) {
    if (fitsOneLine(title, titleStyle(step.fontSize), width)) return { lines: [title.trim()], ...step };
  }
  const smallest = steps[steps.length - 1] ?? { fontSize: 76, lineHeight: 82 };
  const style = titleStyle(smallest.fontSize);
  const balanced = balancedTwoLines(title, style, width);
  const lines = balanced ?? clampLines(title, style, width, 2);
  return { lines, ...smallest };
}

/** The most lines a headline may take ("Read more." / "Write more." / "Talk about it."). */
const PAGE_LINES_MOST = 3;

/**
 * The biggest step at which every one of some lines fits on one line.
 *
 * @param lines - the lines
 * @param width - the room in pixels
 * @param start - where the steps start
 * @returns the size and lines, or null when they don't fit even at the smallest step
 */
function biggestStepForLines(lines: string[], width: number, start: TitleStart): FittedLines | null {
  for (const step of titleStepsFor(start)) {
    if (lines.every((line) => fitsOneLine(line, titleStyle(step.fontSize), width))) return { lines, ...step };
  }
  return null;
}

/**
 * The home page's headline on a card: one sentence a line, as the home page's hero shows it
 * ("Read more." / "Write more." / "Talk about it.", Robert, 12 Dec 2026, replacing Version 57's one
 * line wherever it fitted); else the page's own lines; else the whole headline on one line; else
 * fitTitle(). Each choice takes the biggest step at which all its lines fit.
 *
 * @param pageLines - the page's lines, empty ones left out by the caller
 * @param width - the room in pixels
 * @param start - where its steps start
 * @returns the size and lines
 */
export function fitTitleInLines(pageLines: string[], width: number, start: TitleStart = 'normal'): FittedLines {
  const lines = pageLines.map((line) => line.trim()).filter((line) => line !== '');
  const whole = lines.join(' ');
  // Step 1: each sentence on a line of its own, then the page's own break (two or three lines).
  const sentenceLines = lines.flatMap((line) => line.split(/(?<=[.!?])\s+/u));
  for (const candidate of [sentenceLines, lines]) {
    if (candidate.length < 2 || candidate.length > PAGE_LINES_MOST) continue;
    const fitted = biggestStepForLines(candidate, width, start);
    if (fitted !== null) return fitted;
  }
  // Step 2: a headline of one sentence (or more than three) on one line when it fits.
  const oneLine = biggestStepForLines([whole], width, start);
  if (oneLine !== null) return oneLine;
  return fitTitle(whole, width, start);
}

/** The quote steps (board .lp-q, Version 88), each with the most lines it may take in the card's height. */
const QUOTE_STEPS: { fontSize: number; lineHeight: number; mostLines: number }[] = [
  { fontSize: 96, lineHeight: 108, mostLines: 2 },
  { fontSize: 86, lineHeight: 98, mostLines: 2 },
  { fontSize: 76, lineHeight: 88, mostLines: 3 },
];

/** The most lines a quote takes at its smallest step. */
const QUOTE_MOST_LINES = 3;

/**
 * A quote broken at the comma, colon or semicolon nearest its middle, when both halves fit
 * ("Marley was dead: / to begin with.").
 *
 * @param quote - the words
 * @param style - the font and size
 * @param width - the room in pixels
 * @returns the two lines, or null when no such mark gives two lines that fit
 */
function breakAtMark(quote: string, style: TextStyle, width: number): [string, string] | null {
  const middle = quote.length / 2;
  const marks = [...quote.matchAll(/[,:;](?=\s)/gu)].map((match) => (match.index ?? 0) + 1);
  marks.sort((left, right) => Math.abs(left - middle) - Math.abs(right - middle));
  for (const position of marks) {
    const first = quote.slice(0, position).trim();
    const second = quote.slice(position).trim();
    if (first !== '' && second !== '' && fitsOneLine(first, style, width) && fitsOneLine(second, style, width)) {
      return [first, second];
    }
  }
  return null;
}

/**
 * A quote's lines at one size: one line, else two at a mark, else two balanced, else wrapped.
 *
 * @param quote - the words
 * @param style - the font and size
 * @param width - the room in pixels
 * @returns the lines (perhaps more than three)
 */
function quoteLinesAt(quote: string, style: TextStyle, width: number): string[] {
  if (fitsOneLine(quote, style, width)) return [quote];
  return breakAtMark(quote, style, width) ?? balancedTwoLines(quote, style, width) ?? wrapWords(quote, style, width);
}

/**
 * A quote's size and lines: the biggest step at which it takes no more lines than that step allows
 * (two at 96 and 86 px, three at 76 px, so the quote, its source and the button fit the card);
 * past that, cut at the end of a sentence that fits, else at a word with "…".
 *
 * @param quote - the quote, without quotation marks
 * @param width - the room in pixels
 * @returns the size and lines
 */
export function fitQuote(quote: string, width: number): FittedLines {
  const text = quote.trim();
  for (const { mostLines, ...step } of QUOTE_STEPS) {
    const lines = quoteLinesAt(text, titleStyle(step.fontSize), width);
    if (lines.length <= mostLines) return { lines, ...step };
  }
  const smallest = { fontSize: 76, lineHeight: 88 };
  const style = titleStyle(smallest.fontSize);
  // A whole sentence that fits three lines reads better than words cut off.
  const sentences = text.match(/[^.!?…]+[.!?…]+/gu) ?? [];
  const firstSentence = (sentences[0] ?? '').trim();
  if (firstSentence !== '' && firstSentence !== text) {
    const lines = wrapWords(firstSentence, style, width);
    if (lines.length <= QUOTE_MOST_LINES) return { lines, ...smallest };
  }
  return { lines: clampLines(text, style, width, QUOTE_MOST_LINES), ...smallest };
}

/** The line under a title: Inter 400 at 44/58 (board .lp-l, Version 88). */
export const LINE_STYLE: TextStyle = { font: 'inter-400', fontSize: 44 };
export const LINE_HEIGHT = 58;

/**
 * The line under a title: at most two lines, cut at a word with "…".
 *
 * @param text - the words
 * @param width - the room in pixels
 * @returns the lines
 */
export function fitLine(text: string, width: number): string[] {
  return clampLines(text.replace(/\s+/gu, ' '), LINE_STYLE, width, 2);
}
