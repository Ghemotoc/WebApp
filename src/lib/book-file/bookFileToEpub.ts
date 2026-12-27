/**
 * Draws the plan of a downloaded classic as an EPUB (story S1-E5-31; board B29c).
 *
 * The e-reader's own font and size stay in charge; the stylesheet only keeps what the text needs:
 * a poem's lines and indents, a play's names, a centred title. Each page says its own language and
 * direction, because the publisher's page is in the reader's language and the chapters are in the
 * book's.
 * Who calls it: src/features/classic-download/. What it calls: zipEpub().
 */
import { escapeXml } from '@/lib/epub/chapterTextToXhtml';
import { zipEpub, type EpubPage } from '@/lib/epub/epubPackage';
import { textDirectionOf } from '@/lib/text-direction';

import type {
  BookBlock,
  BookCoverPicture,
  BookFilePlan,
  BookHeading,
  BookPage,
  BookRun,
} from './bookFileTypes';
import { headingOnOneLine } from './planBookFile';

/** What the text needs from the page; the e-reader decides the rest. */
const stylesheet = `body { margin: 0 5%; line-height: 1.5; }
h1 { margin: 2em 0 1.5em; text-align: center; line-height: 1.3; font-size: 1.4em; }
h2, h3 { margin: 1.5em 0 0.5em; line-height: 1.3; }
h2 { font-size: 1.2em; }
h3 { font-size: 1.05em; }
p { margin: 0; text-indent: 1.5em; }
h1 + p, h2 + p, h3 + p, hr + p, .plain p, .first { text-indent: 0; }
.plain p { margin: 0 0 1em; }
hr { margin: 2em auto; width: 30%; border: none; border-top: 1px solid currentColor; }
blockquote { margin: 1em 2em; }
ul, ol { margin: 1em 0; padding: 0 1.5em; }
.cover { margin: 0; padding: 0; text-align: center; }
.cover img { max-width: 100%; max-height: 100%; }
.title-page { text-align: center; margin-top: 25%; }
.title-page h1 { font-size: 2em; margin: 0 0 0.5em; }
.title-page .chapter { font-weight: bold; font-size: 1.2em; margin-top: 1.5em; }
.title-page .translator { font-style: italic; }
.title-page .made-by { margin-top: 4em; font-weight: bold; }
.publisher { margin-top: 25%; font-size: 0.9em; }
.last { text-align: center; margin-top: 35%; }
.centred { text-align: center; }
.stanza { margin: 0 0 1.2em; page-break-inside: avoid; break-inside: avoid; }
.stanza p { text-indent: -1.4em; margin: 0 0 0 1.4em; }
.stanza .in-1 { margin-inline-start: 2.9em; }
.stanza .in-2 { margin-inline-start: 4.4em; }
.stanza .in-3 { margin-inline-start: 5.9em; }
.stanza .in-4 { margin-inline-start: 7.4em; }
.stanza.centred p { text-indent: 0; margin: 0; }
[dir="rtl"] .stanza p { margin: 0; margin-inline-start: 1.4em; }
.speech, .direction { text-indent: 0; margin: 0 0 0.6em; }
.speech .name { font-weight: bold; text-transform: uppercase; }
.direction { font-style: italic; margin-inline-start: 1.5em; }
.direction.centred { margin-inline-start: 0; }
.cast { margin: 0 0 2em; }
.cast p { text-indent: 0; }
.notes { margin-top: 2em; font-size: 0.9em; }
.notes p { text-indent: 0; margin: 0 0 0.5em; }
nav ol { list-style: none; padding: 0; }
nav li { margin: 0 0 0.4em; }
`;

/** One run: its words escaped, then its look, then its link. */
function runToXhtml(run: BookRun): string {
  if (run.noteNumber !== undefined) {
    const number = run.noteNumber;
    return `<sup><a id="note-ref-${number}" href="#note-${number}" epub:type="noteref" role="doc-noteref">${number}</a></sup>`;
  }
  let words = escapeXml(run.text).replaceAll('\n', '<br/>');
  if (run.isItalic === true) words = `<em>${words}</em>`;
  if (run.isBold === true) words = `<strong>${words}</strong>`;
  return run.link === undefined ? words : `<a href="${escapeXml(run.link)}">${words}</a>`;
}

/** Runs one after another. */
function runsToXhtml(runs: BookRun[]): string {
  return runs.map(runToXhtml).join('');
}

/** A stanza: each line its own paragraph, so a long line wraps under itself. */
function stanzaToXhtml(block: Extract<BookBlock, { kind: 'stanza' }>): string {
  const lines = block.lines.map((line) => {
    const indent = line.indentSteps === 0 ? '' : ` class="in-${line.indentSteps}"`;
    // An empty line keeps its height.
    return `<p${indent}>${runsToXhtml(line.runs) || '&#160;'}</p>`;
  });
  return `<div class="stanza${block.isCentred ? ' centred' : ''}">${lines.join('')}</div>`;
}

/** The notes after the text, each with a link back to its number. */
function notesToXhtml(notes: string[]): string {
  const items = notes.map((note, index) => {
    const number = index + 1;
    const back = `<a href="#note-ref-${number}" role="doc-backlink">${number}.</a>`;
    return `<aside id="note-${number}" epub:type="endnote" role="doc-endnote"><p>${back} ${escapeXml(note)}</p></aside>`;
  });
  return `<section class="notes" epub:type="endnotes" role="doc-endnotes">\n<hr/>\n${items.join('\n')}\n</section>`;
}

/** A list, numbered from its first number. */
function listToXhtml(block: Extract<BookBlock, { kind: 'list' }>): string {
  const items = block.items.map((item) => `<li>${blocksToXhtml(item)}</li>`).join('');
  if (!block.isNumbered) return `<ul>${items}</ul>`;
  const start = block.firstNumber === 1 ? '' : ` start="${block.firstNumber}"`;
  return `<ol${start}>${items}</ol>`;
}

/** A heading inside the chapter; a play's acts and a centred poem's titles stand in the middle. */
function innerHeadingToXhtml(block: Extract<BookBlock, { kind: 'heading' }>): string {
  const centred = block.isCentred ? ' class="centred"' : '';
  return `<h${block.level}${centred}>${runsToXhtml(block.runs)}</h${block.level}>`;
}

/** A play's pieces: the name before its words, or a direction in italics. */
function playPieceToXhtml(block: Extract<BookBlock, { kind: 'speech' | 'direction' }>): string {
  const words = runsToXhtml(block.runs);
  if (block.kind === 'speech') {
    return `<p class="speech"><span class="name">${escapeXml(block.name)}</span> ${words}</p>`;
  }
  return `<p class="direction${block.isCentred ? ' centred' : ''}">${words}</p>`;
}

/** The pieces that hold other pieces or lines. */
function groupToXhtml(
  block: Extract<BookBlock, { kind: 'quote' | 'list' | 'stanza' | 'notes' }>,
): string {
  if (block.kind === 'quote') return `<blockquote>${blocksToXhtml(block.blocks)}</blockquote>`;
  if (block.kind === 'list') return listToXhtml(block);
  if (block.kind === 'stanza') return stanzaToXhtml(block);
  return notesToXhtml(block.notes);
}

/** One piece of the text as XHTML. */
function blockToXhtml(block: BookBlock): string {
  if (block.kind === 'paragraph') return `<p>${runsToXhtml(block.runs)}</p>`;
  if (block.kind === 'heading') return innerHeadingToXhtml(block);
  if (block.kind === 'sceneBreak') return '<hr/>';
  if (block.kind === 'speech' || block.kind === 'direction') return playPieceToXhtml(block);
  return groupToXhtml(block);
}

/** Pieces one under another. */
function blocksToXhtml(blocks: BookBlock[]): string {
  return blocks.map(blockToXhtml).join('\n');
}

/** A heading's two parts, the place above the title. */
function headingToXhtml(heading: BookHeading): string {
  return [heading.place, heading.title]
    .filter((part) => part !== null)
    .map(escapeXml)
    .join('<br/>');
}

/** The title page. */
function titlePage(page: Extract<BookPage, { kind: 'title' }>): EpubPage {
  const chapter =
    page.chapter === null ? '' : `<p class="chapter">${headingToXhtml(page.chapter)}</p>\n`;
  const translator =
    page.translatorLine === null
      ? ''
      : `<p class="translator">${escapeXml(page.translatorLine)}</p>\n`;
  const body = `<section class="title-page plain" epub:type="titlepage">
<h1>${escapeXml(page.title)}</h1>
<p>${escapeXml(page.author)}</p>
${chapter}${translator}<p class="made-by">${escapeXml(page.madeBy)}</p>
</section>`;
  return { id: 'title', fileName: 'title.xhtml', heading: page.title, body, isListed: false };
}

/** What a page in the reader's language needs beside its words. */
type WordsPageLook = Pick<EpubPage, 'languageCode' | 'isRightToLeft'>;

/** The publisher's page; it has no heading (Laura, LEGAL), so the file names it by the title. */
function publisherPage(
  page: Extract<BookPage, { kind: 'publisher' }>,
  title: string,
  look: WordsPageLook,
): EpubPage {
  const paragraphs = page.paragraphs.map((runs) => `<p>${runsToXhtml(runs)}</p>`).join('\n');
  const body = `<section class="publisher plain" epub:type="copyright-page">\n${paragraphs}\n</section>`;
  const file = { id: 'publisher', fileName: 'publisher.xhtml', heading: title, isListed: false };
  return { ...file, body, ...look };
}

/** One chapter; a play's characters come first. */
function chapterPage(
  page: Extract<BookPage, { kind: 'chapter' }>,
  number: number,
  listedAs: string,
): EpubPage {
  const cast = page.cast?.members.map((member) => {
    const note = member.note === '' ? '' : ` ${escapeXml(member.note)}`;
    return `<p><strong>${escapeXml(member.name)}</strong>${note}</p>`;
  });
  const castSection =
    page.cast === null
      ? ''
      : `<section class="cast">\n<h2>${escapeXml(page.cast.heading)}</h2>\n${cast?.join('\n')}\n</section>\n`;
  const body = `<section epub:type="chapter">
<h1>${headingToXhtml(page.heading)}</h1>
${castSection}${blocksToXhtml(page.blocks)}
</section>`;
  const fileName = `chapter-${number}.xhtml`;
  return { id: `chapter-${number}`, fileName, heading: listedAs, body, isListed: true };
}

/** The last page, with the way back to the book. */
function lastPage(
  page: Extract<BookPage, { kind: 'last' }>,
  title: string,
  look: WordsPageLook,
): EpubPage {
  const link = `<a href="${escapeXml(page.link.url)}">${escapeXml(page.link.text)}</a>`;
  const body = `<section class="last plain" epub:type="backmatter">
<p>${escapeXml(page.line)}</p>
<p>${link}</p>
</section>`;
  const file = { id: 'last', fileName: 'last.xhtml', heading: title, isListed: false };
  return { ...file, body, ...look };
}

/** What the contents call each chapter: "3. The storm", or a prologue's name. */
function contentsNames(plan: BookFilePlan): Map<number, string> {
  const contents = plan.pages.find((page) => page.kind === 'contents');
  return new Map(
    (contents?.entries ?? []).map((entry) => [
      entry.chapterIndex,
      entry.number === null ? entry.title : `${entry.number}. ${entry.title}`,
    ]),
  );
}

/** The plan's pages as XHTML pages; the cover and the contents are the package's own work. */
function epubPages(plan: BookFilePlan): EpubPage[] {
  const names = contentsNames(plan);
  const look: WordsPageLook = {
    languageCode: plan.wordsLanguageCode,
    isRightToLeft: textDirectionOf(plan.wordsLanguageCode) === 'rtl',
  };
  let chapterIndex = 0;
  return plan.pages.flatMap((page) => {
    if (page.kind === 'title') return [titlePage(page)];
    if (page.kind === 'publisher') return [publisherPage(page, plan.title, look)];
    if (page.kind === 'last') return [lastPage(page, plan.title, look)];
    if (page.kind !== 'chapter') return [];
    const listedAs = names.get(chapterIndex) ?? headingOnOneLine(page.heading);
    chapterIndex += 1;
    return [chapterPage(page, chapterIndex, listedAs)];
  });
}

/**
 * Makes the EPUB.
 *
 * @param plan - the pages, from planBookFile()
 * @param cover - the cover as a picture
 * @returns the .epub file's bytes
 * Errors: none of its own; JSZip's are passed on.
 */
export function bookFileToEpub(plan: BookFilePlan, cover: BookCoverPicture): Promise<Uint8Array> {
  const coverPage = plan.pages.find((page) => page.kind === 'cover');
  const contents = plan.pages.find((page) => page.kind === 'contents');
  return zipEpub({
    title: plan.title,
    author: plan.author,
    languageCode: plan.languageCode,
    isRightToLeft: plan.isRightToLeft,
    identifier: plan.identifier,
    modifiedAt: plan.textChangedAt,
    usesModifiedDateInside: true,
    cover,
    coverDescription: coverPage?.description ?? plan.title,
    // EPUB always needs its contents file; with one chapter it stays out of the reading order.
    contentsHeading: contents?.heading ?? plan.title,
    contentsLanguageCode: contents === undefined ? undefined : plan.wordsLanguageCode,
    showsContentsPage: contents !== undefined,
    pagesBeforeContents: new Set(['title', 'publisher']),
    stylesheet,
    pages: epubPages(plan),
    pictures: [],
  });
}
