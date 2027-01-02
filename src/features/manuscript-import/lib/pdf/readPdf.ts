/**
 * Reads the text of a PDF inside the import's background worker (story S1-E3-41; Sam's conditions
 * and Quinn's library, 2 Jan 2027).
 *
 * Only text comes out: nothing is drawn, no script runs, nothing is fetched, and the file's details
 * (the author's name, the program) are never asked for. Text placed outside the page or too small to
 * see stays out.
 * Who calls it: manuscriptWorker.ts. What it calls: pdf.js (pdfjs-dist) and pdfBlocks.ts.
 */
import { getDocument, type PDFDocumentProxy } from 'pdfjs-dist/legacy/build/pdf.mjs';

import type { TextContent } from 'pdfjs-dist/types/src/display/api';

import { MAXIMUM_PDF_PAGES, MAXIMUM_TEXT_BYTES } from '../importLimits';
import { ManuscriptProblem } from '../manuscriptFile';

import { pdfSections, type PdfSections } from './pdfBlocks';
import type { PdfPage, PdfPiece } from './pdfTypes';

/** Fewer letters than this on an average page means the pages are pictures. */
const FEWEST_LETTERS_A_PAGE = 20;

/** Text smaller than this can't be read on paper, so the writer didn't mean it to be seen. */
const SMALLEST_SIZE = 2;

/**
 * pdf.js normally starts a worker of its own. We are in one already, which the page can stop at any
 * moment, so its reading part is handed over to run here.
 */
async function readHere() {
  const scope = globalThis as { pdfjsWorker?: unknown };
  scope.pdfjsWorker ??= await import('pdfjs-dist/legacy/build/pdf.worker.mjs');
}

/** Opens the file, or says why it can't be opened. */
async function openPdf(bytes: Uint8Array): Promise<PDFDocumentProxy> {
  await readHere();
  try {
    // No fonts are installed and no helper files are fetched.
    return await getDocument({
      data: bytes,
      disableFontFace: true,
      useSystemFonts: false,
      useWorkerFetch: false,
      useWasm: false,
      verbosity: 0,
    }).promise;
  } catch (error) {
    const isLocked = error instanceof Error && error.name === 'PasswordException';
    throw new ManuscriptProblem(isLocked ? 'password' : 'broken');
  }
}

/** Whether a piece can be seen: on the page, and large enough to read. */
function isSeen({ text, left, baseline, width, size }: PdfPiece, view: number[]): boolean {
  const [pageLeft = 0, pageBottom = 0, pageRight = 0, pageTop = 0] = view;
  const isAcross = left < pageRight && left + width > pageLeft;
  const isDown = baseline < pageTop && baseline > pageBottom;
  return isAcross && isDown && (size >= SMALLEST_SIZE || text.trim() === '');
}

/** One item of pdf.js as a piece, or nothing when it isn't text that can be seen on the page. */
function pieceOf(item: TextContent['items'][number], view: number[]): PdfPiece[] {
  if (!('str' in item) || item.str === '') return [];
  const [a = 0, b = 0, , , left = 0, baseline = 0] = item.transform as number[];
  const piece = {
    text: item.str,
    left,
    baseline,
    width: item.width,
    size: Math.hypot(a, b) || item.height,
    isRightToLeft: item.dir === 'rtl',
  };
  return isSeen(piece, view) ? [piece] : [];
}

/** The text of one page, without what lies outside it. */
async function readPage(document: PDFDocumentProxy, number: number): Promise<PdfPage> {
  const page = await document.getPage(number);
  const { items } = await page.getTextContent();
  const pieces = items.flatMap((item) => pieceOf(item, page.view));
  const [pageLeft = 0, , pageRight = 0] = page.view;
  page.cleanup();
  return { width: pageRight - pageLeft, pieces };
}

/** How many letters a page holds. */
function lettersOf({ pieces }: PdfPage): number {
  return pieces.reduce((sum, piece) => sum + piece.text.trim().length, 0);
}

/** Reads every page, up to the limits. */
async function readPages(document: PDFDocumentProxy): Promise<PdfPage[]> {
  if (document.numPages > MAXIMUM_PDF_PAGES) throw new ManuscriptProblem('tooLong');
  const pages: PdfPage[] = [];
  let letters = 0;
  for (let number = 1; number <= document.numPages; number += 1) {
    const page = await readPage(document, number);
    letters += lettersOf(page);
    if (letters > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
    pages.push(page);
  }
  if (letters < FEWEST_LETTERS_A_PAGE * pages.length) throw new ManuscriptProblem('noText');
  return pages;
}

/**
 * The headings and paragraphs of a PDF file.
 *
 * @param bytes - the file
 * @param languageCode - the story's language
 * @returns its sections, with wrapped lines joined and with every line kept
 * @throws ManuscriptProblem 'password', 'broken', 'noText' or 'tooLong'
 */
export async function readPdf(bytes: Uint8Array, languageCode: string): Promise<PdfSections> {
  const document = await openPdf(bytes);
  try {
    return pdfSections(await readPages(document), languageCode);
  } finally {
    await document.loadingTask.destroy();
  }
}
