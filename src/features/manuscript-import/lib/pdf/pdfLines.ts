/**
 * Puts the pieces of each PDF page into lines, in reading order, and drops the page numbers and the
 * titles that every page repeats (story S1-E3-41).
 *
 * A PDF keeps no lines: only pieces of text and where each stands. Who calls it: pdfBlocks.ts.
 * What it calls: nothing.
 */
import type { PdfLine, PdfPage, PdfPiece } from './pdfTypes';

/** A page with two columns has at least this many lines in each. */
const FEWEST_COLUMN_LINES = 10;

/** Ligatures and the joined shapes of Arabic letters, which some PDFs keep as one sign each. */
const LETTER_SHAPES = /[\uFB00-\uFB06\uFB50-\uFDFF\uFE70-\uFEFC]+/g;

/** A line that is only a page number: 12, - 12 -, xiv. */
const PAGE_NUMBER = /^\W*(?:\d{1,4}|[ivxlc]{1,7})\W*$/i;

/** A page number at one end of a header: "12 CHAPTER ONE". */
const NUMBER_AT_AN_END = /^\d{1,4}\s|\s\d{1,4}$/;

/** The lowest and highest line of some pieces. */
function heightsOf(pieces: PdfPiece[]): [number, number] {
  const heights = pieces.map((piece) => piece.baseline);
  return [Math.min(...heights), Math.max(...heights)];
}

/** Whether a cut at this distance from the left leaves two columns that stand side by side. */
function isColumnGap(pieces: PdfPiece[], cut: number): boolean {
  const left = pieces.filter((piece) => piece.left + piece.width <= cut);
  const right = pieces.filter((piece) => piece.left >= cut);
  const crossing = pieces.length - left.length - right.length;
  // Almost nothing crosses the gap, and each side holds a good part of the text.
  if (crossing > pieces.length * 0.02) return false;
  if (left.length < pieces.length * 0.3 || right.length < pieces.length * 0.3) return false;
  const lineCount = (side: PdfPiece[]) => new Set(side.map((p) => Math.round(p.baseline))).size;
  if (lineCount(left) < FEWEST_COLUMN_LINES || lineCount(right) < FEWEST_COLUMN_LINES) return false;
  // Text at different heights on each side, such as a signature, is not two columns.
  const [lowLeft, highLeft] = heightsOf(left);
  const [lowRight, highRight] = heightsOf(right);
  const shared = Math.min(highLeft, highRight) - Math.max(lowLeft, lowRight);
  return shared > 0.6 * Math.min(highLeft - lowLeft, highRight - lowRight);
}

/** The pieces of one page as one column, or as two with the left one first. */
function columnsOf({ width, pieces }: PdfPage): PdfPiece[][] {
  const printed = pieces.filter((piece) => piece.text.trim() !== '');
  if (printed.length < 2 * FEWEST_COLUMN_LINES) return [pieces];
  for (let cut = width * 0.4; cut <= width * 0.6; cut += 3) {
    if (!isColumnGap(printed, cut)) continue;
    return [pieces.filter((p) => p.left < cut), pieces.filter((p) => p.left >= cut)];
  }
  return [pieces];
}

/** Groups pieces that stand at (almost) the same height, from the top of the page down. */
function rowsOf(pieces: PdfPiece[]): PdfPiece[][] {
  const sorted = [...pieces].sort((a, b) => b.baseline - a.baseline || a.left - b.left);
  const rows: PdfPiece[][] = [];
  let height = Number.POSITIVE_INFINITY;
  for (const piece of sorted) {
    const row = rows.at(-1);
    if (row !== undefined && Math.abs(height - piece.baseline) < piece.size * 0.4) {
      row.push(piece);
    } else {
      rows.push([piece]);
      height = piece.baseline;
    }
  }
  return rows;
}

/** The words of one row, with a space wherever the page leaves one. */
function wordsOfRow(ordered: PdfPiece[], isRightToLeft: boolean): string {
  const words = ordered.map((piece, index) => {
    const before = ordered[index - 1];
    if (before === undefined) return piece.text;
    const gap = isRightToLeft
      ? before.left - (piece.left + piece.width)
      : piece.left - (before.left + before.width);
    return gap > piece.size * 0.2 ? ` ${piece.text}` : piece.text;
  });
  return words
    .join('')
    .replace(LETTER_SHAPES, (shapes) => shapes.normalize('NFKC'))
    .replace(/\s+/g, ' ')
    .trim();
}

/** One row of pieces as a line, or null for a row of spaces. */
function lineOf(row: PdfPiece[]): PdfLine | null {
  const printed = row.filter((piece) => piece.text.trim() !== '');
  if (printed.length === 0) return null;
  const isRightToLeft = row.filter((piece) => piece.isRightToLeft).length > row.length / 2;
  const ordered = [...row].sort((a, b) => (isRightToLeft ? b.left - a.left : a.left - b.left));
  return {
    text: wordsOfRow(ordered, isRightToLeft),
    left: Math.min(...printed.map((piece) => piece.left)),
    right: Math.max(...printed.map((piece) => piece.left + piece.width)),
    baseline: Math.max(...printed.map((piece) => piece.baseline)),
    size: Math.max(...printed.map((piece) => piece.size)),
    isRightToLeft,
    columnRight: 0,
  };
}

/** Says where a full line ends, so a line that stops early can be told from one that wrapped. */
function withColumnRight(lines: PdfLine[], pageWidth: number, isOnlyColumn: boolean): PdfLine[] {
  const rights = lines.map((line) => line.right).sort((a, b) => a - b);
  const usual = rights[Math.floor((rights.length - 1) * 0.9)] ?? 0;
  const margin = Math.min(...lines.map((line) => line.left));
  // A page of short lines, such as a poem, has no full line: the margins are then even.
  const hasFullLines = usual - margin > 0.6 * (pageWidth - 2 * margin);
  const columnRight = hasFullLines || !isOnlyColumn ? usual : pageWidth - margin;
  return lines.map((line) => ({ ...line, columnRight }));
}

/** The lines of one page in reading order. */
function linesOfPage(page: PdfPage): PdfLine[] {
  const columns = columnsOf(page);
  return columns.flatMap((column) => {
    const lines = rowsOf(column).flatMap((row) => lineOf(row) ?? []);
    return withColumnRight(lines, page.width, columns.length === 1);
  });
}

/** A header without its numbers, so "Page 3" and "Page 4" count as the same. */
function patternOf(text: string): string {
  return text.replace(/\d+/g, '#').toLowerCase();
}

/** Takes out page numbers and repeated titles at the top and bottom of the pages. */
function withoutRunningLines(pages: PdfLine[][]): PdfLine[][] {
  const counts = new Map<string, number>();
  for (const lines of pages) {
    for (const line of new Set([lines[0], lines.at(-1)])) {
      if (line === undefined) continue;
      const pattern = patternOf(line.text);
      counts.set(pattern, (counts.get(pattern) ?? 0) + 1);
    }
  }
  /** Whether a line at the edge of a page is there for the pages, not for the story. */
  const isRunning = (line: PdfLine) => {
    const count = counts.get(patternOf(line.text)) ?? 0;
    if (PAGE_NUMBER.test(line.text)) return true;
    if (pages.length >= 4 && count > pages.length * 0.4) return true;
    // A header that changes with the chapter, in capitals, with the page number at one end.
    const isCapitals = line.text === line.text.toUpperCase();
    return NUMBER_AT_AN_END.test(line.text) && count >= 2 && isCapitals;
  };
  return pages.map((lines) =>
    lines.filter((line, index) => {
      const isAtAnEdge = index === 0 || index === lines.length - 1;
      return !(isAtAnEdge && pages.length > 1 && isRunning(line));
    }),
  );
}

/**
 * The lines of a whole PDF.
 *
 * @param pages - the pages with their pieces of text
 * @returns each page's lines in reading order, without page numbers and running titles
 */
export function pdfLines(pages: PdfPage[]): PdfLine[][] {
  return withoutRunningLines(pages.map(linesOfPage));
}
