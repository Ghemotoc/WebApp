/**
 * The sizing system for the cards' words (board P07 "When the words are longer", canvas Version 50,
 * NEWLOOK-13b; Robert, 11 Dec 2026: titles on one line wherever possible, sized for real words, not
 * hand-fitted examples; the third size step of canvas Version 88, Robert, 12 Dec 2026: "one size
 * bigger, or even 1.5", kit ag.css). Every width is measured with the card fonts' own letter widths
 * (font-widths.ts), not guessed from the number of letters, and every text is split into the lines
 * it will be drawn in, so satori draws exactly what was measured.
 *
 * The fit system of canvas Version 96 (P07 "How the words fit", P08 "The longest words", Robert,
 * 12 Dec 2026):
 * - A title starts at 108 px (a writer's name at 124, a sentence at 96) and steps down 8 px at a
 *   time to 72 on one line; then two balanced lines at 84, 76 or 68; then three lines at 64, cut at
 *   a word with "…". A title with no spaces stays on one line down to 56 px, then is cut.
 * - The home page's headline takes one sentence a line ("Read more." / "Write more." / "Talk about
 *   it.", Robert, 12 Dec 2026).
 * - A quote keeps at most 40 letters (cut at a sentence end, else a word with "…"), at 108, 96, 84
 *   or 76 px in at most three lines, broken at the mark nearest its middle.
 * - The writer line ("by @username") is 42, 36 or 30 px on its own line; a pen name then wraps to
 *   two lines, a username is cut with "…". It never drops.
 * - Other lines are 42 or 36 px on one line, then two lines at 36, cut with "…".
 * - The quiet line under the writer stays on one line; the facts beside the button drop last-first.
 * Who calls it: card-parts.ts and top-fit.ts. What it calls: FONT_WIDTHS in font-widths.ts.
 */
import { FONT_WIDTHS } from './font-widths.ts';

/** The four card fonts, named like their files in fonts/. */
export type CardFont = 'inter-400' | 'inter-600' | 'literata-600' | 'literata-600-italic';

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

/** The room between two words where a line may end: not before "?" or "»" and not after "«", as in French. */
export const LINE_MAY_END = /(?<![«\s])\s+(?![\s?!:;»])/u;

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
  for (const word of text.trim().split(LINE_MAY_END)) {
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
 * A line cut by letters so it fits with "…" after it, for words that must not lose their last word
 * whole (a username: "by @averylongusern…", never "by…").
 *
 * @param text - the line
 * @param style - the font, size and spacing
 * @param width - the room in pixels
 * @returns the cut line
 */
export function cutLettersWithEllipsis(text: string, style: TextStyle, width: number): string {
  const letters = [...text.trim()];
  while (letters.length > 1 && !fitsOneLine(`${letters.join('').trimEnd()}…`, style, width)) letters.pop();
  return `${letters.join('').trimEnd()}…`;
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

/** The one-line title sizes step down 8 px at a time to 72 (P07 "How the words fit", Version 96). */
const ONE_LINE_STEP = 8;
const ONE_LINE_SMALLEST = 72;
/** A one-line title's line height: 1.05 of its size (board .lp-t, Version 96). */
const ONE_LINE_LEADING = 1.05;
/** Two balanced lines at 84, 76 or 68 px, 1.08 line height (Version 96). */
const TWO_LINE_SIZES = [84, 76, 68];
const TWO_LINE_LEADING = 1.08;
/** Past two lines: three lines at 64 px (one line at 72 when only one is left), 1.1 line height. */
const THREE_LINE_SIZE = 64;
const CUT_LEADING = 1.1;
/** A title with no spaces (a username) shrinks on one line 4 px at a time down to 56 px, then is cut. */
const NO_SPACE_STEP = 4;
const NO_SPACE_SMALLEST = 56;

/**
 * The smaller sizes of a website page's words, tried before a word is cut or a sentence broken
 * (S1-E18-41; Robert, 24 Dec 2026, on long titles: "then the text size just becomes smaller").
 */
const SMALLER_SIZES = [60, 56, 52, 48];

/** Where a title's steps start: large (a writer's name), normal, or sentence (a thread, the site). */
export type TitleStart = 'large' | 'normal' | 'sentence';

/** The first step of each start: 124, 108 or 96 px (board .lp-t.xl, .lp-t and .lp-t.m). */
const START_SIZES: Record<TitleStart, number> = { large: 124, normal: 108, sentence: 96 };

/**
 * The one-line sizes a title of a start may take: its first size, then 8 px smaller each step,
 * down to 72 px (124 → 116 → … → 76; 108 → 100 → … → 76; 96 → 88 → 80 → 72).
 *
 * @param start - where the steps start
 * @returns the steps, biggest first
 */
function titleStepsFor(start: TitleStart): { fontSize: number; lineHeight: number }[] {
  const steps: { fontSize: number; lineHeight: number }[] = [];
  for (let fontSize = START_SIZES[start]; fontSize >= ONE_LINE_SMALLEST; fontSize -= ONE_LINE_STEP) {
    steps.push({ fontSize, lineHeight: Math.round(fontSize * ONE_LINE_LEADING) });
  }
  return steps;
}

/** A title's style at a size: Literata 600 with the board's -0.02 em spacing. */
export function titleStyle(fontSize: number): TextStyle {
  return { font: 'literata-600', fontSize, letterSpacing: -0.02 * fontSize };
}

/**
 * A title with no spaces (a username on a writer's card) can't wrap: it shrinks on one line from
 * its first size down to 56 px, then is cut with "…" at 56 px (Version 96, rule 3).
 *
 * @param title - the title, one word
 * @param width - the room in pixels
 * @param start - where its sizes start
 * @returns the size and line
 */
function fitOneWordTitle(title: string, width: number, start: TitleStart): FittedLines {
  for (let fontSize = START_SIZES[start]; fontSize >= NO_SPACE_SMALLEST; fontSize -= NO_SPACE_STEP) {
    if (fitsOneLine(title, titleStyle(fontSize), width)) {
      return { lines: [title], fontSize, lineHeight: Math.round(fontSize * CUT_LEADING) };
    }
  }
  const line = cutWithEllipsis(title, titleStyle(NO_SPACE_SMALLEST), width);
  return { lines: [line], fontSize: NO_SPACE_SMALLEST, lineHeight: Math.round(NO_SPACE_SMALLEST * CUT_LEADING) };
}

/**
 * A title's size and lines (P07 "How the words fit", canvas Version 96, Robert, 12 Dec 2026):
 * one line at the biggest step that fits (down to 72 px); else two balanced lines at 84, 76 or
 * 68 px; else three lines at 64 px, cut at a word with "…". When the card's height takes lines
 * away (maxLines), a title keeps two lines, or one at 72 px, cut with "…".
 *
 * @param title - the title
 * @param width - the room in pixels (titles may run over the cat's column)
 * @param start - where its steps start
 * @param maxLines - the most lines the card's height leaves it: 3 (the default), 2 or 1
 * @returns the size and lines
 */
export function fitTitle(title: string, width: number, start: TitleStart = 'normal', maxLines = 3): FittedLines {
  const text = title.trim().replace(/\s+/gu, ' ');
  // Step 1: a username or any word without spaces stays on one line.
  if (!text.includes(' ')) return fitOneWordTitle(text, width, start);
  // Step 2: one line at the biggest step that fits.
  for (const step of titleStepsFor(start)) {
    if (fitsOneLine(text, titleStyle(step.fontSize), width)) return { lines: [text], ...step };
  }
  // Step 3: two balanced lines at 84, 76 or 68 px.
  if (maxLines >= 2) {
    for (const fontSize of TWO_LINE_SIZES) {
      const balanced = balancedTwoLines(text, titleStyle(fontSize), width);
      if (balanced !== null) return { lines: balanced, fontSize, lineHeight: Math.round(fontSize * TWO_LINE_LEADING) };
    }
  }
  // Step 4: three lines at 64 px (or what the height leaves), cut at a word with "…".
  const mostLines = Math.max(1, Math.min(3, maxLines));
  const fontSize = mostLines === 1 ? ONE_LINE_SMALLEST : THREE_LINE_SIZE;
  const lines = clampLines(text, titleStyle(fontSize), width, mostLines);
  return { lines, fontSize, lineHeight: Math.round(fontSize * CUT_LEADING) };
}

/**
 * A website page's title (S1-E18-41): fitted like any title, but it gets smaller, down to 48 px, before
 * a word is cut.
 *
 * @param title - the title
 * @param width - the room in pixels
 * @param start - where its steps start
 * @param maxLines - the most lines the card's height leaves it: 3 (the default), 2 or 1
 * @returns the size and lines
 */
export function fitPageTitle(title: string, width: number, start: TitleStart = 'normal', maxLines = 3): FittedLines {
  const text = title.trim().replace(/\s+/gu, ' ');
  const fitted = fitTitle(text, width, start, maxLines);
  // Step 1: every word fits at the usual sizes.
  if (fitted.lines.join(' ') === text) return fitted;
  // Step 2: the first smaller size that holds every word.
  for (const fontSize of SMALLER_SIZES) {
    const lines = wrapWords(text, titleStyle(fontSize), width);
    const isWhole = lines.length <= maxLines && lines.every((line) => fitsOneLine(line, titleStyle(fontSize), width));
    if (isWhole) return { lines, fontSize, lineHeight: Math.round(fontSize * CUT_LEADING) };
  }
  // Step 3: too long even then: cut at the usual size.
  return fitted;
}

/** The most lines a headline may take ("Read more." / "Write more." / "Talk about it."). */
const PAGE_LINES_MOST = 3;

/**
 * The biggest step at which every one of some lines fits on one line.
 *
 * @param lines - the lines
 * @param width - the room in pixels
 * @param start - where the steps start
 * @param mayBeSmaller - true to try the smaller sizes after the last step
 * @returns the size and lines, or null when they don't fit even at the smallest size
 */
function biggestStepForLines(
  lines: string[],
  width: number,
  start: TitleStart,
  mayBeSmaller = false,
): FittedLines | null {
  const smaller = [THREE_LINE_SIZE, ...SMALLER_SIZES].map((fontSize) => ({
    fontSize,
    lineHeight: Math.round(fontSize * ONE_LINE_LEADING),
  }));
  for (const step of [...titleStepsFor(start), ...(mayBeSmaller ? smaller : [])]) {
    if (lines.every((line) => fitsOneLine(line, titleStyle(step.fontSize), width))) return { lines, ...step };
  }
  return null;
}

/**
 * The home page's headline on a card: one sentence a line, as the home page's hero shows it
 * ("Read more." / "Write more." / "Talk about it.", Robert, 12 Dec 2026, replacing Version 57's one
 * line wherever it fitted), in smaller words when a sentence is long ("Converse sobre isso.",
 * S1-E18-41); else the page's own lines; else the whole headline on one line; else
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
    const fitted = biggestStepForLines(candidate, width, start, candidate === sentenceLines);
    if (fitted !== null) return fitted;
  }
  // Step 2: a headline of one sentence (or more than three) on one line when it fits.
  const oneLine = biggestStepForLines([whole], width, start);
  if (oneLine !== null) return oneLine;
  return fitTitle(whole, width, start);
}

/** The quote sizes (Version 96, rule 6): 108, 96, 84 or 76 px, 1.1 line height, at most three lines. */
const QUOTE_SIZES = [108, 96, 84, 76];
const QUOTE_LEADING = 1.1;
/** A quote keeps at most 40 characters (Version 96, Robert, 12 Dec 2026). */
export const QUOTE_MOST_LETTERS = 40;
/** A sentence end counts as a cut only in the quote's second half (from the 20th letter). */
const QUOTE_SENTENCE_FROM = 20;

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
 * A quote cut to 40 letters at most (Version 96, rule 6): at the last sentence end within them
 * when one falls in their second half, else at the last whole word, with "…".
 *
 * @param quote - the words
 * @returns the words to draw
 */
export function cutQuote(quote: string): string {
  const text = quote.trim().replace(/\s+/gu, ' ');
  const letters = [...text];
  if (letters.length <= QUOTE_MOST_LETTERS) return text;
  const head = letters.slice(0, QUOTE_MOST_LETTERS + 1).join('');
  // Step 1: the last sentence end inside the first 41 letters, if it is past the 20th.
  const sentenceEnds = [...head.matchAll(/[.!?…](?=\s|$)/gu)].map((match) => match.index ?? 0);
  const lastEnd = sentenceEnds[sentenceEnds.length - 1];
  if (lastEnd !== undefined && lastEnd >= QUOTE_SENTENCE_FROM) return head.slice(0, lastEnd + 1);
  // Step 2: the last whole word that leaves room for "…".
  const room = letters.slice(0, QUOTE_MOST_LETTERS - 1).join('');
  const lastSpace = room.lastIndexOf(' ');
  const cut = lastSpace > QUOTE_MOST_LETTERS / 2 ? room.slice(0, lastSpace) : room;
  return `${cut.replace(/[\s,;:·–—-]+$/u, '')}…`;
}

/**
 * A quote's size and lines: cut to 40 letters, then the biggest of 108, 96, 84 and 76 px at
 * which it takes no more lines than the card's height leaves it; past that, 76 px cut with "…".
 *
 * @param quote - the quote, without quotation marks
 * @param width - the room in pixels
 * @param maxLines - the most lines: 3 (the default) or 2
 * @returns the size and lines
 */
export function fitQuote(quote: string, width: number, maxLines = 3): FittedLines {
  const text = cutQuote(quote);
  for (const fontSize of QUOTE_SIZES) {
    const lines = quoteLinesAt(text, titleStyle(fontSize), width);
    if (lines.length <= maxLines) return { lines, fontSize, lineHeight: Math.round(fontSize * QUOTE_LEADING) };
  }
  const fontSize = QUOTE_SIZES[QUOTE_SIZES.length - 1] ?? 76;
  return { lines: clampLines(text, titleStyle(fontSize), width, maxLines), fontSize, lineHeight: Math.round(fontSize * QUOTE_LEADING) };
}

/** The writer line's sizes (Version 96, rule 4): 42, 36 or 30 px on one line, 1.24 line height. */
const WRITER_SIZES = [42, 36, 30];
const WRITER_LEADING = 1.24;
/** At 30 px a pen name wraps to two lines of 38 px. */
const WRITER_SMALLEST = 30;
const WRITER_WRAP_HEIGHT = 38;

/**
 * The writer line ("by @username", "by Pen Name"): one line at 42, 36 or 30 px; past that a pen
 * name (with spaces) wraps to two lines at 30 px and a username is cut with "…". It never drops
 * (Version 96, rule 4).
 *
 * @param text - the whole line, "by" included
 * @param name - the name alone (pen name or @username), to tell the two apart
 * @param width - the room in pixels
 * @returns the size and lines
 */
export function fitWriter(text: string, name: string, width: number): FittedLines {
  const line = text.trim();
  for (const fontSize of WRITER_SIZES) {
    if (fitsOneLine(line, { font: 'inter-600', fontSize }, width)) {
      return { lines: [line], fontSize, lineHeight: Math.round(fontSize * WRITER_LEADING) };
    }
  }
  const style: TextStyle = { font: 'inter-600', fontSize: WRITER_SMALLEST };
  // A username is one word: cut it by letters, so "by @averylongusern…" keeps most of the name.
  const lines = name.trim().includes(' ') ? clampLines(line, style, width, 2) : [cutLettersWithEllipsis(line, style, width)];
  return { lines, fontSize: WRITER_SMALLEST, lineHeight: WRITER_WRAP_HEIGHT };
}

/**
 * Whether a writer line fits on one line at a size the writer line takes.
 *
 * @param text - the whole line
 * @param width - the room in pixels
 * @returns true when it needs no second line
 */
export function writerFitsOneLine(text: string, width: number): boolean {
  return WRITER_SIZES.some((fontSize) => fitsOneLine(text.trim(), { font: 'inter-600', fontSize }, width));
}

/** The other lines' sizes (Version 96, rule 5): 42 or 36 px on one line (1.3), then two lines at 36/46. */
const OTHER_LINE_SIZES = [42, 36];
const OTHER_LINE_LEADING = 1.3;
const OTHER_LINE_SMALLEST = 36;
const OTHER_LINE_WRAP_HEIGHT = 46;

/**
 * A line under a title (the story's name on a chapter card in Inter 600, a blurb or a writer's
 * line in Inter 400): one line at 42 or 36 px, then up to maxLines lines at 36 px, cut with "…".
 *
 * @param text - the words
 * @param font - inter-600 (.lp-m) or inter-400 (.lp-l)
 * @param width - the room in pixels
 * @param maxLines - 2 (the default) or 1 when the card's height takes a line away
 * @returns the size and lines
 */
export function fitOtherLine(text: string, font: CardFont, width: number, maxLines = 2): FittedLines {
  const line = text.trim().replace(/\s+/gu, ' ');
  for (const fontSize of OTHER_LINE_SIZES) {
    if (fitsOneLine(line, { font, fontSize }, width)) {
      return { lines: [line], fontSize, lineHeight: Math.round(fontSize * OTHER_LINE_LEADING) };
    }
  }
  const lines = clampLines(line, { font, fontSize: OTHER_LINE_SMALLEST }, width, maxLines);
  return { lines, fontSize: OTHER_LINE_SMALLEST, lineHeight: OTHER_LINE_WRAP_HEIGHT };
}

/** The quiet line: Inter 400 at 36/44, in the card's own words color (Sasha, 1 Jan 2027). */
export const QUIET_STYLE: TextStyle = { font: 'inter-400', fontSize: 36 };
export const QUIET_LINE_HEIGHT = 44;
/** The smallest the quiet line gets before it is cut. */
const QUIET_SMALLEST = 28;

/**
 * The quiet line on one line ("Fiction · Classic"): at 36 px, smaller when it is a little too long,
 * and cut with "…" only when it is too long at 28 px. Words that may never be lost ("For mature
 * readers") are short in every language, and card-look.test.ts keeps them so.
 *
 * @param text - the words
 * @param width - the room in pixels
 * @returns the size and the line
 */
export function fitQuietLine(text: string, width: number): FittedLines {
  const line = text.trim().replace(/\s+/gu, ' ');
  let fontSize = QUIET_STYLE.fontSize;
  while (fontSize > QUIET_SMALLEST && !fitsOneLine(line, { ...QUIET_STYLE, fontSize }, width)) fontSize -= 2;
  const style = { ...QUIET_STYLE, fontSize };
  const fitted = fitsOneLine(line, style, width) ? line : cutWithEllipsis(line, style, width);
  return { lines: [fitted], fontSize, lineHeight: QUIET_LINE_HEIGHT };
}

/** A fact cut shorter than 12 letters says too little to keep (Version 96, rule 8). */
const FACT_FEWEST_LETTERS = 12;

/**
 * The facts beside the button (Version 96, rule 8): the last fact drops first until they fit the
 * room; a single fact still too long is cut with "…", or drops when fewer than 12 letters fit.
 *
 * @param factsLine - the facts joined by " · "
 * @param style - the facts' font and size
 * @param width - the room beside the button
 * @returns the facts to draw, or an empty text for none
 */
export function fitFacts(factsLine: string, style: TextStyle, width: number): string {
  if (factsLine.trim() === '') return '';
  const facts = factsLine.split(' · ');
  while (facts.length > 1 && !fitsOneLine(facts.join(' · '), style, width)) facts.pop();
  const kept = facts.join(' · ');
  if (fitsOneLine(kept, style, width)) return kept;
  const cut = cutWithEllipsis(kept, style, width);
  return [...cut].length - 1 >= FACT_FEWEST_LETTERS ? cut : '';
}
