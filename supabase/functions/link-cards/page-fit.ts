/**
 * How the words of a page's link picture fit (S1-E18-65; Sasha's math, 2 January 2027, section 4).
 *
 * The title is never cut: it takes the biggest size at which every word fits the column, the title and
 * the line under it stand above the button, and no line reaches the cat. The line under the title is one
 * whole sentence. It goes when the title gets bigger without it, or when it would reach the cat.
 *
 * Who calls it: page-card.ts. What it calls: the letter widths in fit.ts.
 */
import { BIG_CAT_WIDTH, CARD_PADDING_X, CARD_PADDING_Y } from './card-parts.ts';
import { CARD_HEIGHT, CARD_WIDTH } from './cards.ts';
import { textWidth, type CardFont, type TextStyle } from './fit.ts';

/** A word of a title, which may belong to the title's colored end. */
export interface TitleWord {
  text: string;
  isAccent: boolean;
}

/** One line of a title. */
export type TitleLine = TitleWord[];

/** Where the words stand, and the sizes they may take. */
export interface PageColumn {
  /** The left edge of the words on the picture. */
  left: number;
  /** How wide the words may run. */
  width: number;
  /** The title's sizes, the biggest first. */
  sizes: readonly number[];
  /** The most lines of the title. */
  mostLines: number;
  /** The most lines in the biggest size, unless the page breaks the title itself. */
  mostLinesAtBiggest: number;
  /** Below this size, the title is tried again without the line under it. */
  wantsAtLeast: number;
  /** The line's size and the widest it may run. */
  lineSize: number;
  lineWidth: number;
  /** The most rows of the line; a longer one is left out. */
  mostLineRows: number;
  /** The least room between the words and the button. */
  gapAboveButton: number;
}

/** The height inside the padding, and the button's. */
export const INSIDE_HEIGHT = CARD_HEIGHT - 2 * CARD_PADDING_Y;
export const BUTTON_HEIGHT = 88;
/** The room between the piece and the words, and the piece's size. */
export const PIECE_GAP = 64;
export const PIECE_WIDTH = 400;

/** A picture with words only. */
export const wideColumn: PageColumn = {
  left: CARD_PADDING_X,
  width: CARD_WIDTH - 2 * CARD_PADDING_X,
  sizes: [120, 104, 92, 80, 72, 64, 56],
  mostLines: 3,
  mostLinesAtBiggest: 2,
  wantsAtLeast: 80,
  lineSize: 36,
  lineWidth: 880,
  mostLineRows: 4,
  gapAboveButton: 44,
};

/** A picture with a piece of the page beside the words. */
export const narrowColumn: PageColumn = {
  left: CARD_PADDING_X + PIECE_WIDTH + PIECE_GAP,
  width: CARD_WIDTH - 2 * CARD_PADDING_X - PIECE_WIDTH - PIECE_GAP,
  sizes: [76, 68, 60, 54, 48, 44],
  mostLines: 4,
  mostLinesAtBiggest: 4,
  wantsAtLeast: 60,
  lineSize: 30,
  lineWidth: 592,
  // Sasha, 2 January 2027: three or four small rows beside a piece are too many.
  mostLineRows: 2,
  gapAboveButton: 32,
};

/** Line heights, the title's letter spacing in em, and how far the first line is pulled up. */
export const TITLE_LEADING = 1.1;
export const LINE_LEADING = 1.35;
export const TITLE_PULL_UP = 12;
export const LINE_GAP = 24;
export const TITLE_SPACING = -0.01;
export const ACCENT_SPACING = 0.03;

/** The cat's left edge and its ears: it stands 48 px past the right edge and 84 px past the foot. */
const CAT_LEFT = CARD_WIDTH + 48 - BIG_CAT_WIDTH;
const CAT_TOP = CARD_HEIGHT + 84 - Math.round((BIG_CAT_WIDTH * 1189) / 1094);
/** How far Literata's letters reach past their line, in em, above and below. */
const TITLE_OVERHANG = 0.19;

/** A title that is too long for every size goes on getting smaller, down to this. */
const SMALLEST_TITLE = 24;
const SMALLER_STEP = 4;

/** The words of a picture with their sizes. */
export interface FittedPage {
  titleLines: TitleLine[];
  titleSize: number;
  /** The line under the title, in as many rows as it needs; empty when it is left out. */
  lineRows: string[];
}

/**
 * A word's font.
 *
 * @param word - the word
 * @returns upright Literata, or the italic one for a title's colored end
 */
function fontOf(word: TitleWord): CardFont {
  return word.isAccent ? 'literata-600-italic' : 'literata-600';
}

/**
 * How wide some words of a title are on one line.
 *
 * @param line - the words
 * @param size - the title's size
 * @returns the width in pixels
 */
export function titleLineWidth(line: TitleLine, size: number): number {
  const words = line.map((word) =>
    textWidth(word.text, fontOf(word), size, (word.isAccent ? ACCENT_SPACING : TITLE_SPACING) * size),
  );
  const gaps = Math.max(line.length - 1, 0) * titleSpace(size);
  return words.reduce((total, width) => total + width, gaps);
}

/**
 * The room between two words of a title.
 *
 * @param size - the title's size
 * @returns the width of a space
 */
export function titleSpace(size: number): number {
  return textWidth(' ', 'literata-600', size) + TITLE_SPACING * size;
}

/**
 * Fills one row after the other, never wider than the room.
 *
 * @param items - the words
 * @param widthOf - how wide some of them are in one row
 * @param room - the width
 * @returns the rows; a word wider than the room has a row of its own
 */
function rowsOf<Item>(items: Item[], widthOf: (row: Item[]) => number, room: number): Item[][] {
  const rows: Item[][] = [];
  for (const item of items) {
    const row = rows.at(-1);
    if (row !== undefined && widthOf([...row, item]) <= room) row.push(item);
    else rows.push([item]);
  }
  return rows;
}

/**
 * The same number of rows, as even as the words allow, so no short word stands alone at the end
 * (CSS text-wrap: balance does the same).
 *
 * @param items - the words
 * @param widthOf - how wide some of them are in one row
 * @param room - the width
 * @returns the rows
 */
export function balancedRows<Item>(items: Item[], widthOf: (row: Item[]) => number, room: number): Item[][] {
  const wanted = rowsOf(items, widthOf, room).length;
  // The narrowest room that still gives the same number of rows, to a pixel.
  let tooNarrow = 0;
  let wide = room;
  while (wide - tooNarrow > 1) {
    const middle = (tooNarrow + wide) / 2;
    const rows = rowsOf(items, widthOf, middle);
    const fits = rows.length === wanted && rows.every((row) => widthOf(row) <= middle);
    if (fits) wide = middle;
    else tooNarrow = middle;
  }
  return withoutLonelyWord(rowsOf(items, widthOf, wide), widthOf, room);
}

/**
 * Gives a last row of one word the word before it too, when there is room, but never leaves another
 * word alone in the middle ("Where to post / your / writing online").
 *
 * @param rows - the rows
 * @param widthOf - how wide some words are in one row
 * @param room - the width
 * @returns the rows, as many as before
 */
function withoutLonelyWord<Item>(rows: Item[][], widthOf: (row: Item[]) => number, room: number): Item[][] {
  const last = rows.at(-1);
  const before = rows.at(-2);
  const moved = before?.at(-1);
  if (last?.length !== 1 || before === undefined || before.length < 2 || moved === undefined) return rows;
  if (rows.length > 2 && before.length === 2) return rows;
  const fuller = [moved, ...last];
  if (widthOf(fuller) > room) return rows;
  return [...rows.slice(0, -2), before.slice(0, -1), fuller];
}

/**
 * A sentence in balanced rows.
 *
 * @param text - the sentence
 * @param style - its font and size
 * @param room - the width
 * @returns the rows; none for an empty text
 */
export function balancedText(text: string, style: TextStyle, room: number): string[] {
  const words = text.split(/[ \t\r\n]+/u).filter((word) => word !== '');
  const widthOf = (row: string[]) => textWidth(row.join(' '), style.font, style.fontSize, style.letterSpacing ?? 0);
  return balancedRows(words, widthOf, room).map((row) => row.join(' '));
}

/**
 * Whether something stands in the cat's corner.
 *
 * @param bottom - its lower edge on the picture
 * @param right - its right edge
 * @returns true when it comes too near
 */
function reachesCat(bottom: number, right: number): boolean {
  return bottom > CAT_TOP + 6 && right > CAT_LEFT - 16;
}

/**
 * Whether a title can stand at a size.
 *
 * @param lines - the title's lines at that size
 * @param size - the size
 * @param lineHeight - the height of the line under it with its gap, or 0
 * @param column - where the words stand
 * @returns true when nothing is too wide, too tall or too near the cat
 */
function titleFits(lines: TitleLine[], size: number, lineHeight: number, column: PageColumn): boolean {
  const height = lines.length * size * TITLE_LEADING - TITLE_PULL_UP + lineHeight;
  if (height > INSIDE_HEIGHT - BUTTON_HEIGHT - column.gapAboveButton) return false;
  return lines.every((line, index) => {
    const width = titleLineWidth(line, size);
    const top = CARD_PADDING_Y - TITLE_PULL_UP;
    const bottom = top + ((index + 1) * TITLE_LEADING + TITLE_OVERHANG) * size;
    return width <= column.width && !reachesCat(bottom, column.left + width);
  });
}

/**
 * The title's lines at a size: the page's own lines as they are, else the words in balanced lines.
 *
 * @param pageLines - the title; more than one line when the page breaks it itself (the home page)
 * @param size - the size
 * @param width - the room
 * @returns the lines
 */
function titleLinesAt(pageLines: TitleLine[], size: number, width: number): TitleLine[] {
  const widthOf = (line: TitleLine) => titleLineWidth(line, size);
  return pageLines.flatMap((line) => balancedRows(line, widthOf, width));
}

/**
 * The biggest title that fits with a line of a given height under it.
 *
 * @param pageLines - the title
 * @param lineHeight - the height of the line under it with its gap, or 0
 * @param column - where the words stand
 * @returns the lines and their size; size 0 when no size of the column fits
 */
function biggestTitle(
  pageLines: TitleLine[],
  lineHeight: number,
  column: PageColumn,
): { lines: TitleLine[]; size: number } {
  for (const size of column.sizes) {
    const lines = titleLinesAt(pageLines, size, column.width);
    if (lines.length > column.mostLines || hasShortWordAlone(lines)) continue;
    if (size === column.sizes[0] && standsOnButton(pageLines, lines, column)) continue;
    if (titleFits(lines, size, lineHeight, column)) return { lines, size };
  }
  return { lines: [], size: 0 };
}

/**
 * Whether a title in the biggest size comes too near the button (Sasha, 2 January 2027). The home page's
 * headline may: it breaks its own lines and is the whole picture.
 *
 * @param pageLines - the title as the page breaks it
 * @param lines - its lines on the picture
 * @param column - where the words stand
 * @returns true when the next smaller size looks better
 */
function standsOnButton(pageLines: TitleLine[], lines: TitleLine[], column: PageColumn): boolean {
  return pageLines.length === 1 && lines.length > column.mostLinesAtBiggest;
}

/** A word this short never fills a line of its own between or after longer ones ("für", "fra"). */
const SHORT_WORD_LETTERS = 3;

/**
 * Whether a line of a title holds nothing but one very short word. A smaller title reads better.
 *
 * @param lines - the title's lines
 * @returns true when a line after the first one does
 */
function hasShortWordAlone(lines: TitleLine[]): boolean {
  return lines.slice(1).some((line) => line.length === 1 && (line[0]?.text.length ?? 0) <= SHORT_WORD_LETTERS);
}

/**
 * A title that is too long for the column's sizes: smaller and in more lines, so no word is ever cut.
 *
 * @param pageLines - the title
 * @param column - where the words stand
 * @returns the lines and their size
 */
function verySmallTitle(pageLines: TitleLine[], column: PageColumn): { lines: TitleLine[]; size: number } {
  let size = column.sizes.at(-1) ?? SMALLEST_TITLE;
  let lines = titleLinesAt(pageLines, size, column.width);
  while (size > SMALLEST_TITLE && !titleFits(lines, size, 0, column)) {
    size -= SMALLER_STEP;
    lines = titleLinesAt(pageLines, size, column.width);
  }
  return { lines, size };
}

/**
 * Fits a page's title and the line under it.
 *
 * @param pageLines - the title's words; more than one line when the page breaks it itself
 * @param line - one whole sentence, or an empty text
 * @param column - where the words stand
 * @returns the lines and sizes
 */
export function fitPage(pageLines: TitleLine[], line: string, column: PageColumn): FittedPage {
  // Step 1: the title with its line.
  const style: TextStyle = { font: 'inter-400', fontSize: column.lineSize };
  const allRows = balancedText(line, style, column.lineWidth);
  const rows = allRows.length > column.mostLineRows ? [] : allRows;
  const rowHeight = column.lineSize * LINE_LEADING;
  const lineHeight = rows.length === 0 ? 0 : LINE_GAP + rows.length * rowHeight;
  const withLine = biggestTitle(pageLines, lineHeight, column);
  // Step 2: a small title is tried again without the line, which stays away if that helps.
  const alone = withLine.size < column.wantsAtLeast ? biggestTitle(pageLines, 0, column) : withLine;
  const keepsLine = withLine.size > 0 && withLine.size >= alone.size;
  const title = keepsLine ? withLine : alone;
  if (title.size === 0) {
    const small = verySmallTitle(pageLines, column);
    return { titleLines: small.lines, titleSize: small.size, lineRows: [] };
  }
  // Step 3: the line goes too when it would reach the cat.
  const lineTop = CARD_PADDING_Y - TITLE_PULL_UP + title.lines.length * title.size * TITLE_LEADING + LINE_GAP;
  const hitsCat = rows.some((row, index) =>
    reachesCat(lineTop + (index + 1) * rowHeight, column.left + textWidth(row, style.font, style.fontSize)),
  );
  return { titleLines: title.lines, titleSize: title.size, lineRows: keepsLine && !hitsCat ? rows : [] };
}

/** The smallest words of a button, so they can be read in a chat. */
const SMALLEST_BUTTON = 26;

/** The button's words and sides at a size. */
export interface FittedButton {
  fontSize: number;
  side: number;
}

/**
 * The button's size: 36 px words, smaller only when it would come nearer than 12 px to the cat.
 *
 * @param label - its words
 * @param column - where the words stand
 * @returns the size of its words, never under 26 px, and the room at each side
 */
export function fitPageButton(label: string, column: PageColumn): FittedButton {
  let button: FittedButton = { fontSize: 36, side: 44 };
  while (button.fontSize > SMALLEST_BUTTON && !isClearOfCat(label, button, column)) {
    const fontSize = button.fontSize - 2;
    button = { fontSize, side: fontSize < 32 ? 28 : 36 };
  }
  return button;
}

/** Whether a button of a size ends before the cat. */
function isClearOfCat(label: string, { fontSize, side }: FittedButton, column: PageColumn): boolean {
  return column.left + textWidth(label, 'inter-600', fontSize) + 2 * side <= CAT_LEFT - 12;
}

/**
 * Whether a button's words have room beside the cat.
 *
 * @param label - its words
 * @param column - where the words stand
 * @returns false when even the smallest words would touch the cat, so the picture needs a shorter button
 */
export function buttonHasRoom(label: string, column: PageColumn): boolean {
  return isClearOfCat(label, fitPageButton(label, column), column);
}
