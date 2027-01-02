/**
 * The shapes the PDF import passes along (story S1-E3-41).
 *
 * Who uses them: readPdf.ts makes the pieces, pdfLines.ts turns them into lines and pdfBlocks.ts
 * turns the lines into paragraphs. Nothing here ever goes to a log: it holds the writer's text.
 */

/** One piece of text as the PDF places it. Distances are in points, from the bottom left corner. */
export interface PdfPiece {
  text: string;
  left: number;
  /** The height of the line the piece stands on; larger is higher up the page. */
  baseline: number;
  width: number;
  size: number;
  /** True for a piece written from right to left. */
  isRightToLeft: boolean;
}

/** One page of a PDF. */
export interface PdfPage {
  width: number;
  pieces: PdfPiece[];
}

/** One line of text, as the reader's eye sees it. */
export interface PdfLine {
  text: string;
  left: number;
  right: number;
  baseline: number;
  size: number;
  isRightToLeft: boolean;
  /** Where a full line of this column ends, filled in by pdfLines.ts. */
  columnRight: number;
}
