/**
 * Breaks a paragraph into lines itself, for the scripts the PDF library can't break (story
 * S1-E5-31): right-to-left text, whose lines must be known before they are put in seen order, and
 * Thai, which has no spaces between its words.
 *
 * Every word is measured with the same font reader the PDF library uses (fontkit), so a line that
 * fits here fits there. It is loaded only for a book that needs it.
 * Who calls it: pdfText.ts. What it calls: lineInSeenOrder(), splitByFont() and fontkit.
 */
import type { Font } from 'fontkit';

import type { BookRun } from '../bookFileTypes';
import { hasRightToLeftLetter, lineInSeenOrder, type LinePiece } from './bidiLine';
import { fileOfRun, splitByFont, type PdfFontFile, type PdfFontName } from './pdfFonts';

/** Measures one piece of text at size 1. */
export type MeasureText = (text: string, file: PdfFontFile) => number;

/** How a paragraph's lines are filled. */
export interface LineRoom {
  /** The width of the first line and of the lines after it, in points. */
  firstWidth: number;
  otherWidth: number;
  fontSize: number;
  isRightToLeft: boolean;
  mainFont: PdfFontName;
  measure: MeasureText;
}

/** A word with the space after it: where it starts and ends in the paragraph. */
interface Word {
  start: number;
  end: number;
  /** True when the writer ended the line here. */
  endsLine: boolean;
}

const thaiLetter = /\p{Script=Thai}/u;
/** A word with the spaces or the hyphen after it, or a new line. */
const wordPattern = /\n|[^\s\u2010-\u2014-]*(?:[\u2010-\u2014-]+|[^\S\n]+|(?=\n)|$)/gu;
/** How much smaller a footnote's number is, as pdfmake draws it. */
const raisedNumberSize = 0.58;
/** A little spare room, so rounding never pushes a line's last piece down. */
const spareRoom = 0.5;

/**
 * Whether a paragraph needs its lines broken here.
 *
 * @param text - the paragraph's words
 * @returns true for right-to-left and Thai letters
 */
export function needsMeasuredLines(text: string): boolean {
  return hasRightToLeftLetter(text) || thaiLetter.test(text);
}

/**
 * A measurer over opened fonts; a word that comes back isn't measured again.
 *
 * @param fonts - the fonts by file name
 * @returns the measuring function
 */
export function measurerOf(fonts: Map<PdfFontFile, Font>): MeasureText {
  const known = new Map<string, number>();
  return (text, file) => {
    const key = `${file}:${text}`;
    const before = known.get(key);
    if (before !== undefined) return before;
    const font = fonts.get(file);
    if (font === undefined) throw new Error(`The PDF font ${file} isn't loaded.`);
    const width = font.layout(text).advanceWidth / font.unitsPerEm;
    known.set(key, width);
    return width;
  };
}

/** Thai words, found by the browser's own word list; every other script ends words at spaces. */
function thaiWords(text: string): Word[] {
  const segments = new Intl.Segmenter('th', { granularity: 'word' }).segment(text);
  return [...segments].map(({ segment, index }) => ({
    start: index,
    end: index + segment.length,
    endsLine: segment === '\n',
  }));
}

/** The paragraph's words in order. */
function wordsOf(text: string): Word[] {
  if (thaiLetter.test(text)) return thaiWords(text);
  return [...text.matchAll(wordPattern)]
    .filter((match) => match[0] !== '')
    .map((match) => ({
      start: match.index,
      end: match.index + match[0].length,
      endsLine: match[0] === '\n',
    }));
}

/** A paragraph's text with, for each letter, the run it belongs to. */
interface JoinedRuns {
  text: string;
  runIndexes: number[];
  runs: BookRun[];
}

/** Joins the runs; their looks are looked up again by run number. */
function joinRuns(runs: BookRun[]): JoinedRuns {
  return {
    runs,
    text: runs.map((run) => run.text).join(''),
    runIndexes: runs.flatMap((run, index) => Array<number>(run.text.length).fill(index)),
  };
}

/** The width of a stretch of the paragraph, look by look and font by font. */
function widthOf(joined: JoinedRuns, start: number, end: number, room: LineRoom): number {
  let width = 0;
  let from = start;
  while (from < end) {
    const runIndex = joined.runIndexes[from] ?? 0;
    let to = from;
    while (to < end && joined.runIndexes[to] === runIndex) to += 1;
    const run = joined.runs[runIndex];
    const size = room.fontSize * (run?.noteNumber === undefined ? 1 : raisedNumberSize);
    for (const piece of splitByFont(joined.text.slice(from, to), room.mainFont)) {
      const file = fileOfRun(piece.font, run?.isBold === true, run?.isItalic === true);
      width += room.measure(piece.text, file) * size;
    }
    from = to;
  }
  return width;
}

/** Fills the lines word by word; answers where each line starts and ends. */
function fillLines(joined: JoinedRuns, room: LineRoom): { start: number; end: number }[] {
  const lines: { start: number; end: number }[] = [];
  let line = { start: 0, end: 0 };
  let used = 0;
  const finishLine = (nextStart: number) => {
    lines.push(line);
    line = { start: nextStart, end: nextStart };
    used = 0;
  };
  for (const word of wordsOf(joined.text)) {
    if (word.endsLine) {
      finishLine(word.end);
      continue;
    }
    // The space after the word may hang over the edge; the word itself may not.
    const written = joined.text.slice(word.start, word.end).trimEnd().length;
    const wordWidth = widthOf(joined, word.start, word.start + written, room);
    const space = lines.length === 0 ? room.firstWidth : room.otherWidth;
    if (line.end > line.start && used + wordWidth > space - spareRoom) finishLine(word.start);
    line.end = word.end;
    used += widthOf(joined, word.start, word.end, room);
  }
  return [...lines, line];
}

/**
 * Breaks a paragraph into lines and puts each in seen order.
 *
 * @param runs - the paragraph's runs, in written order
 * @param room - the widths, the size and the direction
 * @returns the lines from top to bottom, each as pieces from left to right
 */
export function measuredLines(runs: BookRun[], room: LineRoom): LinePiece[][] {
  const joined = joinRuns(runs);
  return fillLines(joined, room).map(({ start, end }) => {
    const written = joined.text.slice(start, end);
    const from = start + (written.length - written.trimStart().length);
    const to = Math.max(from, start + written.trimEnd().length);
    return lineInSeenOrder(
      joined.text.slice(from, to),
      joined.runIndexes.slice(from, to),
      room.isRightToLeft,
      room.mainFont,
    );
  });
}
