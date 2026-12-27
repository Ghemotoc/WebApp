/**
 * Draws the pages around and between the chapters of a classic's PDF (story S1-E5-31; board B29c):
 * cover, title page, publisher's page, contents with page numbers, chapters, last page.
 *
 * Who calls it: bookFileToPdf(). What it calls: blocksToPdf() and paragraphToPdf().
 */
import type { Content } from 'pdfmake/interfaces';

import type { BookHeading, BookPage } from '../bookFileTypes';
import { headingOnOneLine } from '../planBookFile';
import { blocksToPdf, bodySize } from './pdfBlocks';
import { paragraphToPdf, type ParagraphLook, type PdfPageSetup } from './pdfText';

/** A5 in points, and the margins. */
export const pageSize = { width: 419.53, height: 595.28 };
export const pageMargin = 50;
/** The width of the text. */
export const textWidth = pageSize.width - 2 * pageMargin;
/** The height left for text. */
const textHeight = pageSize.height - 2 * pageMargin;
/** How far down a title page, a chapter and the last page start. */
const titlePageTop = 110;
const chapterTop = 40;
const lastPageTop = 170;
/**
 * The room for a page number in the contents. pdfmake holds the place with five digits until it
 * knows the page, so the room must fit five.
 */
const pageNumberWidth = 44;
/** The muted ink of small lines (tokens.css, --text-muted by day). */
const mutedColor = '#5F5266';

/** The two setups: the book's own language, and the language of the words around it. */
export interface PdfSetups {
  book: PdfPageSetup;
  words: PdfPageSetup;
}

/** The setup for a heading in the reader's language that stands at the side the book starts from. */
function wordsOnBookSide(setups: PdfSetups): PdfPageSetup {
  return { ...setups.words, isRightToLeft: setups.book.isRightToLeft };
}

/** The name a chapter's page number is looked up by. */
function chapterId(index: number): string {
  return `chapter-${index + 1}`;
}

/** The cover, as large as the page allows, in the middle. */
function coverPage(): Content {
  // A cover is 2:3 and A5 a little wider, so the height decides.
  const width = (pageSize.height * 2) / 3;
  const left = (pageSize.width - width) / 2;
  return {
    image: 'cover',
    fit: [width, pageSize.height],
    absolutePosition: { x: left, y: 0 },
  };
}

/** The title page. The product's name at its foot is the page's footer. */
function titlePage(page: Extract<BookPage, { kind: 'title' }>, setups: PdfSetups): Content[] {
  const centred = { align: 'center' as const };
  const title = paragraphToPdf(
    [{ text: page.title, isBold: true }],
    { ...centred, fontSize: 24, spaceBefore: titlePageTop, spaceAfter: 14 },
    setups.book,
  );
  const author = paragraphToPdf([{ text: page.author }], { ...centred, fontSize: 13 }, setups.book);
  const chapter = page.chapter === null ? [] : headingLines(page.chapter, 26, setups);
  const translator =
    page.translatorLine === null
      ? []
      : paragraphToPdf(
          [{ text: page.translatorLine, isItalic: true }],
          { ...centred, fontSize: bodySize, spaceBefore: 12 },
          setups.words,
        );
  return [...title, ...author, ...chapter, ...translator];
}

/** The names a heading carries for page numbers, links and the PDF reader's list. */
type HeadingMarks = Pick<ParagraphLook, 'id' | 'outlineText'>;

/** A heading's lines in the middle: the place small above the title, or one of them alone. */
function headingLines(
  heading: BookHeading,
  spaceBefore: number,
  setups: PdfSetups,
  marks: HeadingMarks = {},
): Content[] {
  const { place, title } = heading;
  const large = { fontSize: 17, align: 'center' as const };
  if (place === null || title === null) {
    const runs = [{ text: title ?? place ?? '', isBold: true }];
    return paragraphToPdf(
      runs,
      { ...large, spaceBefore, ...marks },
      title === null ? setups.words : setups.book,
    );
  }
  const small = { fontSize: 12, align: 'center' as const, color: mutedColor };
  return [
    ...paragraphToPdf([{ text: place }], { ...small, spaceBefore, ...marks }, setups.words),
    ...paragraphToPdf([{ text: title, isBold: true }], { ...large, spaceBefore: 4 }, setups.book),
  ];
}

/** The publisher's page, at the foot of its page as printed books have it. */
function publisherPage(
  page: Extract<BookPage, { kind: 'publisher' }>,
  setup: PdfPageSetup,
): Content[] {
  const lines = page.paragraphs.flatMap((runs) =>
    paragraphToPdf(runs, { fontSize: 9, spaceAfter: 7 }, setup),
  );
  return [
    {
      layout: { defaultBorder: false, paddingLeft: noPadding, paddingRight: noPadding },
      table: {
        widths: ['*'],
        // A little under the full height, so rounding never starts a second page.
        heights: [textHeight - 12],
        body: [[{ stack: lines, verticalAlignment: 'bottom' }]],
      },
    } as Content,
  ];
}

/** The table of the publisher's page keeps the text at the margins. */
function noPadding(): number {
  return 0;
}

/** The contents: each chapter with its page number, both a link to the chapter. */
function contentsPage(page: Extract<BookPage, { kind: 'contents' }>, setups: PdfSetups): Content[] {
  const heading = paragraphToPdf(
    [{ text: page.heading, isBold: true }],
    { fontSize: 17, spaceBefore: chapterTop, spaceAfter: 16 },
    wordsOnBookSide(setups),
  );
  const { isRightToLeft } = setups.book;
  const nameSetup = { ...setups.book, textWidth: textWidth - pageNumberWidth };
  const rows = page.entries.map((entry): Content => {
    const name = entry.number === null ? entry.title : `${entry.number}. ${entry.title}`;
    const id = chapterId(entry.chapterIndex);
    const nameColumn = {
      width: '*',
      stack: paragraphToPdf([{ text: name }], { fontSize: bodySize }, nameSetup),
      linkToDestination: id,
    };
    const pageNumber = {
      width: pageNumberWidth,
      pageReference: id,
      font: 'Literata',
      fontSize: bodySize,
      alignment: isRightToLeft ? 'left' : 'right',
    };
    const columns = isRightToLeft ? [pageNumber, nameColumn] : [nameColumn, pageNumber];
    return { columns, margin: [0, 0, 0, 4] } as Content;
  });
  return [...heading, ...rows];
}

/** A play's characters, before its first chapter. */
function castToPdf(
  cast: NonNullable<Extract<BookPage, { kind: 'chapter' }>['cast']>,
  setups: PdfSetups,
): Content[] {
  const heading = paragraphToPdf(
    [{ text: cast.heading, isBold: true }],
    { fontSize: 12, spaceAfter: 8 },
    wordsOnBookSide(setups),
  );
  const members = cast.members.flatMap((member, index) =>
    paragraphToPdf(
      [
        { text: member.name, isBold: true },
        ...(member.note === '' ? [] : [{ text: `  ${member.note}` }]),
      ],
      {
        fontSize: bodySize,
        startInset: 14,
        firstLineIndent: -14,
        spaceAfter: index === cast.members.length - 1 ? 20 : 3,
      },
      setups.book,
    ),
  );
  return [...heading, ...members];
}

/** One chapter on new pages. */
function chapterPage(
  page: Extract<BookPage, { kind: 'chapter' }>,
  index: number,
  setups: PdfSetups,
): Content[] {
  const marks = { id: chapterId(index), outlineText: headingOnOneLine(page.heading) };
  return [
    ...headingLines(page.heading, chapterTop, setups, marks),
    { text: ' ', fontSize: 16 },
    ...(page.cast === null ? [] : castToPdf(page.cast, setups)),
    ...blocksToPdf(page.blocks, setups.book),
  ];
}

/** The last page, with the way back to the book. */
function lastPage(page: Extract<BookPage, { kind: 'last' }>, setup: PdfPageSetup): Content[] {
  return [
    ...paragraphToPdf(
      [{ text: page.line }],
      { fontSize: 13, align: 'center', spaceBefore: lastPageTop, spaceAfter: 10 },
      setup,
    ),
    ...paragraphToPdf(
      [{ text: page.link.text, link: page.link.url }],
      { fontSize: bodySize, align: 'center' },
      setup,
    ),
  ];
}

/** One page of the plan. */
function pageToPdf(page: BookPage, chapterIndex: number, setups: PdfSetups): Content[] {
  switch (page.kind) {
    case 'cover':
      return [coverPage()];
    case 'title':
      return titlePage(page, setups);
    case 'publisher':
      return publisherPage(page, setups.words);
    case 'contents':
      return contentsPage(page, setups);
    case 'chapter':
      return chapterPage(page, chapterIndex, setups);
    case 'last':
      return lastPage(page, setups.words);
  }
}

/**
 * Every page of the plan, each starting on a new page of the file.
 *
 * @param pages - the plan's pages
 * @param setups - the setup for the book's words and for the words around it
 * @returns the content of the whole file
 */
export function pagesToPdf(pages: BookPage[], setups: PdfSetups): Content[] {
  let chapterIndex = -1;
  return pages.map((page, index): Content => {
    if (page.kind === 'chapter') chapterIndex += 1;
    const stack = pageToPdf(page, chapterIndex, setups);
    return index === 0 ? { stack } : { stack, pageBreak: 'before' };
  });
}
