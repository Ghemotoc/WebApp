/**
 * Turns one paragraph of a classic into pdfmake content (story S1-E5-31).
 *
 * Most scripts are left to pdfmake, which breaks the lines itself. Right-to-left text and Thai get
 * their lines from measuredLines.ts and are drawn line by line. Everything is placed by its own
 * margins, never by nested boxes, so both ways look the same.
 * Who calls it: pdfBlocks.ts and bookFileToPdf.ts. What it calls: measuredLines(), splitByFont().
 */
import type { Content, ContentText } from 'pdfmake/interfaces';

import type { BookRun } from '../bookFileTypes';
import type { LinePiece } from './bidiLine';
import { measuredLines, needsMeasuredLines, type MeasureText } from './measuredLines';
import { splitByFont, type PdfFontName } from './pdfFonts';

/** What every paragraph of the file shares. */
export interface PdfPageSetup {
  /** The width between the margins, in points. */
  textWidth: number;
  mainFont: PdfFontName;
  isRightToLeft: boolean;
  /** Measures words; null when the book has no script that needs it. */
  measure: MeasureText | null;
}

/** How one paragraph stands on the page, in points. */
export interface ParagraphLook {
  fontSize: number;
  align?: 'start' | 'center';
  /** Room at the side where lines start, and at the other side. */
  startInset?: number;
  endInset?: number;
  /** How much further in the first line stands; below zero for a hanging indent. */
  firstLineIndent?: number;
  spaceBefore?: number;
  spaceAfter?: number;
  color?: string;
  /** The paragraph's name, for a page number or a link that points to it. */
  id?: string;
  /** Its line in the PDF reader's list of chapters. */
  outlineText?: string;
}

/** The color of a link; the raspberry of the site's links (tokens.css, --color-link). */
const linkColor = '#CA064B';

/** A run's look as pdfmake writes it. */
function lookOfRun(run: BookRun | undefined): Partial<ContentText> {
  if (run === undefined) return {};
  return {
    ...(run.isBold === true ? { bold: true } : {}),
    ...(run.isItalic === true ? { italics: true } : {}),
    ...(run.link === undefined ? {} : { link: run.link, color: linkColor }),
    ...(run.noteNumber === undefined ? {} : { sup: true }),
  };
}

/** What only the first drawn line of a paragraph carries. */
function firstLineMarks(look: ParagraphLook): Partial<ContentText> {
  return {
    ...(look.id === undefined ? {} : { id: look.id }),
    ...(look.outlineText === undefined ? {} : { outline: true, outlineText: look.outlineText }),
  };
}

/** A paragraph whose lines pdfmake breaks. */
function flowingParagraph(runs: BookRun[], look: ParagraphLook, setup: PdfPageSetup): Content {
  const text = runs.flatMap((run) =>
    splitByFont(run.text, setup.mainFont).map((piece) => ({ ...piece, ...lookOfRun(run) })),
  );
  return {
    text,
    fontSize: look.fontSize,
    alignment: look.align === 'center' ? 'center' : 'left',
    leadingIndent: look.firstLineIndent ?? 0,
    margin: [look.startInset ?? 0, look.spaceBefore ?? 0, look.endInset ?? 0, look.spaceAfter ?? 0],
    ...(look.color === undefined ? {} : { color: look.color }),
    ...firstLineMarks(look),
  } as Content;
}

/** The side lines start at. */
function alignmentOf(look: ParagraphLook, isRightToLeft: boolean): 'left' | 'right' | 'center' {
  if (look.align === 'center') return 'center';
  return isRightToLeft ? 'right' : 'left';
}

/** A paragraph whose lines are broken and ordered here. */
function measuredParagraph(
  runs: BookRun[],
  look: ParagraphLook,
  setup: PdfPageSetup,
  measure: MeasureText,
): Content[] {
  // Step 1: the lines, for the width that is left beside the insets.
  const { startInset = 0, endInset = 0, firstLineIndent = 0 } = look;
  const { isRightToLeft, mainFont } = setup;
  const width = setup.textWidth - startInset - endInset;
  const room = { fontSize: look.fontSize, isRightToLeft, mainFont, measure };
  const lines = measuredLines(runs, {
    ...room,
    firstWidth: width - firstLineIndent,
    otherWidth: width,
  });
  // Step 2: each line on its own, with the paragraph's space above the first and below the last.
  return lines.map((line, index) => {
    const start = startInset + (index === 0 ? firstLineIndent : 0);
    const before = index === 0 ? (look.spaceBefore ?? 0) : 0;
    const after = index === lines.length - 1 ? (look.spaceAfter ?? 0) : 0;
    return {
      text: line.length === 0 ? ' ' : line.map((piece) => measuredPiece(piece, runs)),
      fontSize: look.fontSize,
      alignment: alignmentOf(look, isRightToLeft),
      margin: isRightToLeft ? [endInset, before, start, after] : [start, before, endInset, after],
      ...(look.color === undefined ? {} : { color: look.color }),
      ...(index === 0 ? firstLineMarks(look) : {}),
    } as Content;
  });
}

/** One piece of a measured line. */
function measuredPiece(piece: LinePiece, runs: BookRun[]) {
  return {
    text: piece.text,
    font: piece.font,
    noWrap: true,
    // "kern" makes the PDF library shape the piece in one go, spaces included.
    fontFeatures: ['kern'],
    // The line is already trimmed; a space at the end of an Arabic piece stands inside the line.
    preserveLeadingSpaces: true,
    preserveTrailingSpaces: true,
    ...lookOfRun(runs[piece.runIndex]),
  };
}

/**
 * One paragraph.
 *
 * @param runs - its words and their looks
 * @param look - its size and place
 * @param setup - what the whole file shares
 * @returns the content, one item or one for each line
 */
export function paragraphToPdf(
  runs: BookRun[],
  look: ParagraphLook,
  setup: PdfPageSetup,
): Content[] {
  const words = runs.map((run) => run.text).join('');
  const isMeasured = setup.isRightToLeft || needsMeasuredLines(words);
  if (!isMeasured || setup.measure === null) return [flowingParagraph(runs, look, setup)];
  return measuredParagraph(runs, look, setup, setup.measure);
}
