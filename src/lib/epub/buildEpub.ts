/**
 * Builds a story as an EPUB 3 file for Kindle and other e-readers (story S1-E13-05, PRIVACY part
 * f; Robert, 1 Nov 2026, 06:31 to 06:33).
 *
 * The book, in reading order: the cover, the title page, the copyright page, the table of
 * contents (a page too, so it can be read), then every chapter, each its own page, and, when the
 * writer asked for it, "About the writer" at the back (IDEAS-2b). A sample of some chapters says
 * "Sample" on its title and copyright pages and lists the chapters it holds (IDEAS-2b). The file
 * follows the EPUB 3 rules readers check first:
 * - "mimetype" is the ZIP's first file and is stored uncompressed;
 * - META-INF/container.xml points to OEBPS/content.opf, which lists every file (the manifest)
 *   and the reading order (the spine), with the title, the name, the language and the date;
 * - nav.xhtml is the EPUB 3 table of contents, and toc.ncx the same list for older readers;
 * - every page is well-formed XHTML in the story's language, so screen readers and hyphenation
 *   use the right one; the cover is marked as such for shelves and Kindle.
 * Who calls it: src/features/data-export/lib/runEpub.ts. What it calls: chapterTextToXhtml() and
 * zipEpub(), all in the browser (ADR 0012), so the name on the book never leaves the device.
 */
import { chapterTextToXhtml, escapeXml } from './chapterTextToXhtml';
import { zipEpub, type EpubPackagePicture, type EpubPage } from './epubPackage';
import type { EpubBook } from './epubTypes';

/** One chapter picture inside the book. */
interface BookPicture extends EpubPackagePicture {
  /** The picture's ID in the chapter text. */
  pictureId: string;
}

/** The plain stylesheet: the reader's own font and size stay in charge. */
const stylesheet = `body { margin: 0 5%; line-height: 1.5; }
h1 { margin: 2em 0 1em; text-align: center; line-height: 1.2; }
h2, h3 { margin: 1.5em 0 0.5em; }
p { margin: 0 0 0.8em; }
hr { margin: 2em auto; width: 30%; border: none; border-top: 1px solid currentColor; }
blockquote { margin: 1em 2em; font-style: italic; }
figure { margin: 1em 0; text-align: center; }
figure img { max-width: 100%; }
.cover { margin: 0; padding: 0; text-align: center; }
.cover img { max-width: 100%; max-height: 100%; }
.title-page { text-align: center; margin-top: 30%; }
.by-line { font-style: italic; }
.copyright p { font-size: 0.9em; }
.sample { font-weight: bold; margin-top: 2em; }
.note { font-style: italic; }
nav ol { list-style: none; padding: 0; }
`;

/** The chapter pictures that loaded, each with its file name inside the book. */
function picturesOf(book: EpubBook): BookPicture[] {
  return [...book.pictures.entries()].map(([pictureId, image], index) => ({
    id: `picture-${index + 1}`,
    fileName: `images/picture-${index + 1}.${image.type}`,
    image,
    pictureId,
  }));
}

/**
 * A sample's lines for the title and copyright pages: "Sample", then the chapters it holds.
 *
 * @returns XHTML, or an empty text for the whole book
 */
function sampleLines(book: EpubBook): string {
  if (book.sample === null) return '';
  const chapters = book.chapters
    .map((chapter) => `<li>${escapeXml(chapter.heading)}</li>`)
    .join('\n');
  return `<p class="sample">${escapeXml(book.sample.label)}</p>
<p>${escapeXml(book.sample.holdsLine)}</p>
<ul class="sample-chapters">
${chapters}
</ul>`;
}

/** The front pages: the title page and the copyright page. */
function frontPages(book: EpubBook): EpubPage[] {
  // A sample says so on both pages, with its chapters (IDEAS-2b).
  const sample = sampleLines(book);
  const titleBody = `<section class="title-page" epub:type="titlepage">
<h1>${escapeXml(book.title)}</h1>
<p class="by-line">${escapeXml(book.words.byLine)}</p>
${sample}
</section>`;
  const copyrightLines = book.words.copyrightLines
    .map((line) => `<p>${escapeXml(line)}</p>`)
    .join('\n');
  const copyrightBody = `<section class="copyright" epub:type="copyright-page">
<h2>${escapeXml(book.words.copyrightHeading)}</h2>
${sample}
${copyrightLines}
</section>`;
  return [
    { id: 'title', fileName: 'title.xhtml', heading: book.title, body: titleBody, isListed: true },
    {
      id: 'copyright',
      fileName: 'copyright.xhtml',
      heading: book.words.copyrightHeading,
      body: copyrightBody,
      isListed: true,
    },
  ];
}

/** One page per chapter, its heading first. */
function chapterPages(book: EpubBook, pictureFiles: ReadonlyMap<string, string>): EpubPage[] {
  return book.chapters.map((chapter, index) => {
    const text = chapterTextToXhtml(chapter.markdown, {
      pictureFiles,
      embeds: book.embeds,
      words: book.words,
    });
    return {
      id: `chapter-${index + 1}`,
      fileName: `chapter-${index + 1}.xhtml`,
      heading: chapter.heading,
      body: `<section epub:type="chapter">\n<h1>${escapeXml(chapter.heading)}</h1>\n${text}\n</section>`,
      isListed: true,
    };
  });
}

/**
 * "About the writer" at the back, when the writer ticked it (IDEAS-2b): the public bio, then a
 * link to the public profile.
 *
 * @returns the page, or none
 */
function backPages(book: EpubBook): EpubPage[] {
  const about = book.aboutWriter;
  if (about === null) return [];
  const bio = about.bio.trim() === '' ? '' : `<p>${escapeXml(about.bio)}</p>\n`;
  const url = escapeXml(about.profileUrl);
  const body = `<section epub:type="backmatter">
<h1>${escapeXml(about.heading)}</h1>
${bio}<p>${escapeXml(about.linkLine)} <a href="${url}">${url}</a></p>
</section>`;
  return [{ id: 'about', fileName: 'about.xhtml', heading: about.heading, body, isListed: true }];
}

/** The front pages, which stand before the contents. */
const frontPageIds: ReadonlySet<string> = new Set(['title', 'copyright']);

/**
 * Builds the whole book.
 *
 * @param book - the title, the name, the chapters, the pictures and the translated words
 * @returns the .epub file's bytes
 * Errors: none of its own; JSZip's are passed on.
 */
export async function buildEpub(book: EpubBook): Promise<Uint8Array> {
  // Step 1: the pictures, and the pages that point to them.
  const pictures = picturesOf(book);
  const pictureFiles = new Map(pictures.map((picture) => [picture.pictureId, picture.fileName]));
  const pages = [...frontPages(book), ...chapterPages(book, pictureFiles), ...backPages(book)];
  // Step 2: the package file, the contents and the ZIP.
  return zipEpub({
    title: book.title,
    author: book.author,
    languageCode: book.languageCode,
    identifier: `urn:uuid:${book.identifier}`,
    modifiedAt: book.madeAt,
    cover: book.cover,
    coverDescription: book.words.coverAlt,
    contentsHeading: book.words.contents,
    pagesBeforeContents: frontPageIds,
    stylesheet,
    pages,
    pictures,
  });
}
