/**
 * Reads an EPUB book: its pages in reading order and its style sheets (story S1-E3-32).
 *
 * An EPUB is a zip file with web pages. One part lists them and says in which order they are read.
 * Only those pages and the style sheets are opened; pictures, fonts and scripts never are. A book
 * that is locked against copying stays locked: we say that we can't open it (Laura, 31 Dec 2026).
 * Who calls it: manuscriptWorker.ts. What it calls: zipParts.ts, partPath.ts and xmlPieces.ts. The page turns the
 * pages into text (pagesHtml.ts), because a worker has no HTML parser.
 */
import { ManuscriptProblem, type WebPage } from './manuscriptFile';
import { partPath } from './partPath';
import { attributeOf, xmlPieces } from './xmlPieces';
import { EPUB_START } from './zipKind';
import type { ZipParts } from './zipParts';

/** Parts that only a locked book has: Adobe's and Apple's. */
const LOCK_PARTS = ['META-INF/rights.xml', 'META-INF/sinf.xml'];

/** The two ways to scramble a font, which don't lock the book. */
const FONT_SCRAMBLING = new Set([
  'http://www.idpf.org/2008/embedding',
  'http://ns.adobe.com/pdf/enc#RC',
]);

/** A line of the book's list of parts. */
interface ListedPart {
  path: string;
  mediaType: string;
  properties: string;
}

/** What the book's own list says. */
interface BookList {
  parts: Map<string, ListedPart>;
  /** The IDs of the pages in reading order. */
  order: { id: string; isAside: boolean }[];
}

/** A name in an attribute, with "&amp;" as "&". */
function plainName(value: string): string {
  return value.replace(/&amp;/g, '&');
}

/** Stops at a book that is locked against copying. */
async function refuseLocked(zip: ZipParts) {
  if (LOCK_PARTS.some((name) => zip.has(name))) throw new ManuscriptProblem('locked');
  if (!zip.has('META-INF/encryption.xml')) return;
  for (const piece of xmlPieces(await zip.textOf('META-INF/encryption.xml'))) {
    if (piece.kind !== 'start' || !/(?:^|:)EncryptionMethod$/.test(piece.name)) continue;
    const method = attributeOf(piece.attributes, 'Algorithm');
    if (!FONT_SCRAMBLING.has(method)) throw new ManuscriptProblem('locked');
  }
}

/** Where the book's list is. */
async function listPath(zip: ZipParts): Promise<string> {
  for (const piece of xmlPieces(await zip.textOf(EPUB_START))) {
    if (piece.kind === 'start' && /(?:^|:)rootfile$/.test(piece.name)) {
      return partPath('', plainName(attributeOf(piece.attributes, 'full-path')));
    }
  }
  throw new ManuscriptProblem('broken');
}

/** Reads the book's list. The author's name and the other details in it are passed by. */
async function bookList(zip: ZipParts): Promise<BookList> {
  const path = await listPath(zip);
  const list: BookList = { parts: new Map(), order: [] };
  for (const piece of xmlPieces(await zip.textOf(path))) {
    if (piece.kind !== 'start') continue;
    const { attributes } = piece;
    const name = piece.name.replace(/^.*:/, '');
    if (name === 'item') {
      list.parts.set(attributeOf(attributes, 'id'), {
        path: partPath(path, plainName(attributeOf(attributes, 'href'))),
        mediaType: attributeOf(attributes, 'media-type'),
        properties: attributeOf(attributes, 'properties'),
      });
    } else if (name === 'itemref') {
      const isAside = attributeOf(attributes, 'linear') === 'no';
      list.order.push({ id: attributeOf(attributes, 'idref'), isAside });
    }
  }
  return list;
}

/** Elements that close themselves in HTML too. */
const EMPTY_ELEMENTS = /^(?:area|base|br|col|embed|hr|img|input|link|meta|source|track|wbr)$/i;

/**
 * Writes <a id="x"/> as <a id="x"></a>. A book's pages are XML, where both are the same; the HTML
 * parser would leave the first one open and put the rest of the page inside it.
 *
 * @param page - a page of the book
 * @returns the page for the HTML parser
 */
export function withClosedElements(page: string): string {
  return page.replace(/<[^<>]*\/>/g, (tag) => {
    const name = /^<([\w:-]+)/.exec(tag)?.[1] ?? '';
    return name === '' || EMPTY_ELEMENTS.test(name) ? tag : `${tag.slice(0, -2)}></${name}>`;
  });
}

/** Whether a part is a page to read. The list of contents is only for finding the way. */
function isReadingPage({ mediaType, properties }: ListedPart): boolean {
  return /html/.test(mediaType) && !properties.split(' ').includes('nav');
}

/** The book's pages in reading order. A book can name a page twice; it is read once. */
async function readPages(zip: ZipParts, { parts, order }: BookList): Promise<WebPage[]> {
  const pages = new Map<string, WebPage>();
  for (const { id, isAside } of order) {
    const part = parts.get(id);
    if (part === undefined || !isReadingPage(part)) continue;
    const { path } = part;
    if (pages.has(path) || !zip.has(path)) continue;
    pages.set(path, { name: path, html: withClosedElements(await zip.textOf(path)), isAside });
  }
  return Array.from(pages.values());
}

/**
 * Reads the book.
 *
 * @param zip - the opened file
 * @returns its pages in reading order, and the text of its style sheets
 * @throws ManuscriptProblem 'locked', 'broken' or 'tooLong'
 */
export async function readEpub(zip: ZipParts): Promise<{ pages: WebPage[]; styles: string[] }> {
  await refuseLocked(zip);
  const list = await bookList(zip);
  // Step 1: the pages.
  const pages = await readPages(zip, list);
  if (pages.length === 0) throw new ManuscriptProblem('broken');
  // Step 2: the style sheets, which say what is bold, italic or hidden.
  const styles: string[] = [];
  for (const { path, mediaType } of list.parts.values()) {
    if (mediaType === 'text/css' && zip.has(path)) styles.push(await zip.textOf(path));
  }
  return { pages, styles };
}
