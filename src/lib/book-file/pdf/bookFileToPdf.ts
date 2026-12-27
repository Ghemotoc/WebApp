/**
 * Makes the PDF of a downloaded classic (story S1-E5-31; board B29c): A5, Literata, the book's own
 * script, page numbers and a list of chapters.
 *
 * The file says when the text last changed on the site and never when it was downloaded, and it
 * carries no password, lock or mark (Vera, PRIVACY, and Laura, LEGAL, 27 December 2026).
 * Who calls it: src/features/classic-download/. What it calls: pagesToPdf() and loadBookPdf.ts.
 */
import type { Content, TDocumentDefinitions } from 'pdfmake/interfaces';

import type { BookCoverPicture, BookFilePlan } from '../bookFileTypes';
import {
  buildBookPdf,
  loadFontFiles,
  loadFontFromSite,
  loadMeasurer,
  type FontLoader,
} from './loadBookPdf';
import { type MeasureText } from './measuredLines';
import { bodySize } from './pdfBlocks';
import { lineHeightOf, type PdfFontName } from './pdfFonts';
import { pageMargin, pageSize, pagesToPdf, textWidth, type PdfSetups } from './pdfPages';
import type { PdfPlan } from './planForPdf';

/** The fonts whose lines are broken here rather than by pdfmake. */
const measuredFonts: ReadonlySet<PdfFontName> = new Set([
  'BookArabic-400',
  'NotoSerifHebrew-400',
  'NotoSansThaana-400',
  'Sarabun-400',
]);

/** Bytes as the base64 text pdfmake wants for a picture. */
function base64Of(bytes: Uint8Array): string {
  // In steps, because a call takes only so many letters at once.
  const step = 0x8000;
  let letters = '';
  for (let start = 0; start < bytes.length; start += step) {
    letters += String.fromCharCode(...bytes.subarray(start, start + step));
  }
  return btoa(letters);
}

/** The line at the foot of a page: the product's name on the title page, then page numbers. */
function footerOf(plan: BookFilePlan) {
  const titlePage = plan.pages.find((page) => page.kind === 'title');
  // Cover, title page and publisher's page are the first three.
  const pagesWithoutNumber = 3;
  return (currentPage: number, pageCount: number): Content => {
    if (currentPage === 2) {
      return { text: titlePage?.madeBy ?? '', bold: true, fontSize: 13, alignment: 'center' };
    }
    if (currentPage <= pagesWithoutNumber || currentPage === pageCount) return '';
    const line = { text: String(currentPage), font: 'Literata', fontSize: 9 };
    return { ...line, alignment: 'center', margin: [0, 12, 0, 0] };
  };
}

/** The setups for the book's own words and for the words around it. */
function setupsOf(pdf: PdfPlan, measure: MeasureText | null): PdfSetups {
  const { plan, mainFont } = pdf;
  return {
    book: { textWidth, mainFont, isRightToLeft: plan.isRightToLeft, measure },
    words: { textWidth, mainFont: 'Literata', isRightToLeft: plan.isWordsRightToLeft, measure },
  };
}

/** The whole file for pdfmake. */
function definitionOf(
  pdf: PdfPlan,
  cover: BookCoverPicture,
  measure: MeasureText | null,
): TDocumentDefinitions {
  const { plan, mainFont } = pdf;
  const changedAt = new Date(plan.textChangedAt);
  const titlePage = plan.pages.find((page) => page.kind === 'title');
  const pictureType = cover.type === 'jpg' ? 'jpeg' : 'png';
  return {
    info: {
      title: plan.title,
      author: plan.author,
      creator: titlePage?.madeBy ?? '',
      creationDate: changedAt,
      modDate: changedAt,
    },
    language: plan.languageCode,
    displayTitle: true,
    pageSize,
    pageMargins: pageMargin,
    defaultStyle: { font: 'Literata', fontSize: bodySize, lineHeight: lineHeightOf(mainFont) },
    images: { cover: `data:image/${pictureType};base64,${base64Of(cover.data)}` },
    footer: footerOf(plan),
    content: pagesToPdf(plan.pages, setupsOf(pdf, measure)),
  } as TDocumentDefinitions;
}

/**
 * Makes the PDF.
 *
 * @param pdf - the plan, from planForPdf()
 * @param cover - the cover as a picture
 * @param loadFont - fetches a font file; the tests pass their own
 * @returns the .pdf file's bytes
 * @throws when a font or the library can't load, or the file can't be built
 */
export async function bookFileToPdf(
  pdf: PdfPlan,
  cover: BookCoverPicture,
  loadFont: FontLoader = loadFontFromSite,
): Promise<Uint8Array> {
  // Step 1: the book's fonts.
  const files = await loadFontFiles(pdf.fonts, loadFont);
  // Step 2: the measurer, only for a script whose lines are broken here.
  const isMeasured = pdf.plan.isRightToLeft || pdf.fonts.some((font) => measuredFonts.has(font));
  const measure = isMeasured ? await loadMeasurer(files) : null;
  // Step 3: the pages, then the file.
  return buildBookPdf(definitionOf(pdf, cover, measure), pdf.fonts, files);
}
