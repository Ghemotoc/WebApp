/**
 * Puts the pages of a book into an EPUB 3 file (story S1-E13-05; its own file since S1-E5-31, when
 * the classics' downloads started to use it beside a writer's own book).
 *
 * It knows the EPUB rules and nothing about what stands on the pages:
 * - "mimetype" is the ZIP's first file and is stored uncompressed;
 * - META-INF/container.xml points to OEBPS/content.opf, which lists every file (the manifest)
 *   and the reading order (the spine), with the title, the name, the language and the date;
 * - nav.xhtml is the EPUB 3 table of contents, and toc.ncx the same list for older readers.
 * Who calls it: buildEpub() and bookFileToEpub(). What it calls: JSZip.
 */
import JSZip from 'jszip';

import { escapeXml } from './chapterTextToXhtml';
import type { EpubImage } from './epubTypes';

/** One page of the book: its file, its heading for the contents and its XHTML body. */
export interface EpubPage {
  id: string;
  fileName: string;
  heading: string;
  body: string;
  /** Whether the page is listed in the table of contents. */
  isListed: boolean;
  /** The language of the page's words, when it isn't the book's. */
  languageCode?: string;
  /** Which way the page runs; the book's own way when left out. */
  isRightToLeft?: boolean;
}

/** One picture inside the book. */
export interface EpubPackagePicture {
  id: string;
  fileName: string;
  image: EpubImage;
}

/** Everything the file holds. */
export interface EpubPackage {
  title: string;
  author: string;
  /** The book's language code. */
  languageCode: string;
  /** Pages turn from right to left (Arabic, Hebrew); left to right when left out. */
  isRightToLeft?: boolean;
  /** The book's own name for e-readers: a "urn:uuid:…" or an address. */
  identifier: string;
  /** The date EPUB asks for, as an ISO date and time. */
  modifiedAt: string;
  /**
   * True to give every file inside the ZIP that same date, so the file doesn't say when it was
   * downloaded (S1-E5-31). A writer's own book keeps the time it was made.
   */
  usesModifiedDateInside?: boolean;
  cover: EpubImage | null;
  coverDescription: string;
  contentsHeading: string;
  /** The language of the contents' heading, when it isn't the book's. */
  contentsLanguageCode?: string;
  /** False leaves the contents page out of the reading order (a file with one chapter). */
  showsContentsPage?: boolean;
  /** The IDs of the pages that stand before the contents. */
  pagesBeforeContents: ReadonlySet<string>;
  stylesheet: string;
  pages: EpubPage[];
  pictures: EpubPackagePicture[];
}

/** The media type of a picture. */
function mediaTypeOf(image: EpubImage): string {
  return image.type === 'png' ? 'image/png' : 'image/jpeg';
}

/** A whole XHTML page around a body. */
function xhtmlPage(
  book: EpubPackage,
  page: Pick<EpubPage, 'heading' | 'body' | 'languageCode' | 'isRightToLeft'>,
): string {
  const language = escapeXml(page.languageCode ?? book.languageCode);
  const isRightToLeft = page.isRightToLeft ?? book.isRightToLeft ?? false;
  const direction = isRightToLeft ? ' dir="rtl"' : '';
  return `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="${language}" lang="${language}"${direction}>
<head>
<meta charset="UTF-8"/>
<title>${escapeXml(page.heading)}</title>
<link rel="stylesheet" type="text/css" href="style.css"/>
</head>
<body>
${page.body}
</body>
</html>
`;
}

/** The table of contents page (nav.xhtml), which lists every listed page in order. */
function navPage(book: EpubPackage): string {
  const { pages } = book;
  const items = pages
    .filter((page) => page.isListed)
    .map((page) => `<li><a href="${page.fileName}">${escapeXml(page.heading)}</a></li>`)
    .join('\n');
  const firstChapter = pages.find((page) => page.id === 'chapter-1') ?? pages[0];
  const landmarks =
    firstChapter === undefined
      ? ''
      : `<nav epub:type="landmarks" hidden="">
<ol><li><a epub:type="bodymatter" href="${firstChapter.fileName}">${escapeXml(firstChapter.heading)}</a></li></ol>
</nav>`;
  const body = `<nav epub:type="toc" id="toc">
<h1>${escapeXml(book.contentsHeading)}</h1>
<ol>
${items}
</ol>
</nav>
${landmarks}`;
  return xhtmlPage(book, {
    heading: book.contentsHeading,
    body,
    languageCode: book.contentsLanguageCode,
  });
}

/** The older readers' table of contents (toc.ncx). */
function ncxFile(book: EpubPackage): string {
  const points = book.pages
    .filter((page) => page.isListed)
    .map(
      (page, index) => `<navPoint id="point-${index + 1}" playOrder="${index + 1}">
<navLabel><text>${escapeXml(page.heading)}</text></navLabel>
<content src="${page.fileName}"/>
</navPoint>`,
    )
    .join('\n');
  return `<?xml version="1.0" encoding="UTF-8"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1">
<head><meta name="dtb:uid" content="${escapeXml(book.identifier)}"/></head>
<docTitle><text>${escapeXml(book.title)}</text></docTitle>
<navMap>
${points}
</navMap>
</ncx>
`;
}

/** EPUB's date format for "modified": no fractions of a second. */
function modifiedDate(isoDateTime: string): string {
  return `${new Date(isoDateTime).toISOString().slice(0, 19)}Z`;
}

/** The package file (content.opf): the details, every file and the reading order. */
function packageFile(book: EpubPackage): string {
  const { pages, pictures } = book;
  const coverItems =
    book.cover === null
      ? ''
      : `<item id="cover-image" href="images/cover.${book.cover.type}" media-type="${mediaTypeOf(book.cover)}" properties="cover-image"/>
<item id="cover" href="cover.xhtml" media-type="application/xhtml+xml"/>`;
  const pageItems = pages
    .map(
      (page) =>
        `<item id="${page.id}" href="${page.fileName}" media-type="application/xhtml+xml"/>`,
    )
    .join('\n');
  const pictureItems = pictures
    .map(
      (picture) =>
        `<item id="${picture.id}" href="${picture.fileName}" media-type="${mediaTypeOf(picture.image)}"/>`,
    )
    .join('\n');
  // The reading order: the cover, the front pages, the contents, the chapters, then the back
  // page ("About the writer", IDEAS-2b) when there is one.
  const spineIds = [
    ...(book.cover === null ? [] : ['cover']),
    ...pages.filter((page) => book.pagesBeforeContents.has(page.id)).map((page) => page.id),
    ...(book.showsContentsPage === false ? [] : ['nav']),
    ...pages.filter((page) => !book.pagesBeforeContents.has(page.id)).map((page) => page.id),
  ];
  // Arabic and Hebrew books open from the right.
  const turning = book.isRightToLeft === true ? ' page-progression-direction="rtl"' : '';
  const spine = spineIds.map((id) => `<itemref idref="${id}"/>`).join('\n');
  return `<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="book-id" xml:lang="${escapeXml(book.languageCode)}">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
<dc:identifier id="book-id">${escapeXml(book.identifier)}</dc:identifier>
<dc:title>${escapeXml(book.title)}</dc:title>
<dc:creator>${escapeXml(book.author)}</dc:creator>
<dc:language>${escapeXml(book.languageCode)}</dc:language>
<meta property="dcterms:modified">${modifiedDate(book.modifiedAt)}</meta>
${book.cover === null ? '' : '<meta name="cover" content="cover-image"/>'}
</metadata>
<manifest>
<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
<item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
<item id="style" href="style.css" media-type="text/css"/>
${coverItems}
${pageItems}
${pictureItems}
</manifest>
<spine toc="ncx"${turning}>
${spine}
</spine>
</package>
`;
}

/** container.xml: where the package file is. */
const containerFile = `<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles>
<rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
</rootfiles>
</container>
`;

/** The cover page, with the cover picture filling it. */
function coverPage(book: EpubPackage, cover: EpubImage): string {
  const body = `<section class="cover" epub:type="cover">
<img src="images/cover.${cover.type}" alt="${escapeXml(book.coverDescription)}"/>
</section>`;
  return xhtmlPage(book, { heading: book.title, body });
}

/** The options of one file in the ZIP: its date, where the book sets one. */
function zipDate(book: EpubPackage): { date?: Date } {
  return book.usesModifiedDateInside === true ? { date: new Date(book.modifiedAt) } : {};
}

/**
 * Makes the file.
 *
 * @param book - the details, the pages and the pictures
 * @returns the .epub file's bytes
 * Errors: none of its own; JSZip's are passed on.
 */
export async function zipEpub(book: EpubPackage): Promise<Uint8Array> {
  const options = zipDate(book);
  const zip = new JSZip();
  // JSZip would add an entry for each folder, dated now; the files alone are enough.
  const add = (path: string, content: string | Uint8Array) =>
    zip.file(path, content, { ...options, createFolders: false });
  // Step 1: "mimetype" first and uncompressed, then the files that say what is where.
  zip.file('mimetype', 'application/epub+zip', { ...options, compression: 'STORE' });
  add('META-INF/container.xml', containerFile);
  add('OEBPS/content.opf', packageFile(book));
  add('OEBPS/toc.ncx', ncxFile(book));
  add('OEBPS/nav.xhtml', navPage(book));
  add('OEBPS/style.css', book.stylesheet);
  // Step 2: the cover, the pages and the pictures.
  if (book.cover !== null) {
    add(`OEBPS/images/cover.${book.cover.type}`, book.cover.data);
    add('OEBPS/cover.xhtml', coverPage(book, book.cover));
  }
  for (const page of book.pages) add(`OEBPS/${page.fileName}`, xhtmlPage(book, page));
  for (const picture of book.pictures) add(`OEBPS/${picture.fileName}`, picture.image.data);
  return zip.generateAsync({ type: 'uint8array', compression: 'DEFLATE' });
}
