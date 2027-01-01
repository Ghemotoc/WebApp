/**
 * Turns the pages of a book, or one saved web page, into plain HTML (story S1-E3-32).
 *
 * The HTML that comes out has the same shape as the Word reader's: one row of headings, paragraphs,
 * lists and quotes, and the footnotes in a list at the end. From there every kind of file is cleaned
 * and cut in the same way. The pages are parsed into documents that are never shown, so nothing in
 * them runs or loads.
 * Who calls it: manuscriptSections.ts. What it calls: pageStyles.ts, pageFootnotes.ts and
 * pageBlocks.ts.
 */
import { nothingLeftOut, type LeftOut, type WebPage } from './manuscriptFile';
import { pageBlocks } from './pageBlocks';
import { takeFootnotes, type OpenPage } from './pageFootnotes';
import { classLooks, lookOfElement, styleText, type ClassLooks } from './pageStyles';

/** Pictures, which are counted and left out. */
const PICTURES = 'img, svg, object[type^="image"]';

/** Remarks beside the text, in pages that Word wrote. */
const REMARK_MARKS = '.MsoCommentReference';
const REMARKS =
  '[style*="mso-element:comment"], .msocomtxt, .msocomoff, .MsoCommentText, .MsoCommentSubject';

/** Google Docs writes a remark as a footnote: a link to "#cmnt1", and a box at the end with its words. */
const GOOGLE_MARKS = 'a[id^="cmnt_ref"]';
const GOOGLE_REMARKS = 'a[id^="cmnt"]:not([id^="cmnt_ref"])';

/** What is never part of the text: code, menus, page numbers, headers, footers and contents lists. */
const LEFT_OUT = [
  'script, style, template, noscript, iframe, audio, video, nav, rp, [hidden]',
  '[epub\\:type~="pagebreak"], [role="doc-pagebreak"]',
  '[style*="mso-element:header"], [style*="mso-element:footer"], div[title="header"], div[title="footer"]',
  '[class^="MsoToc"], div[id^="Table of Contents"]',
].join(', ');

/** The addresses a link may keep; the editor checks them again. */
const WEB_LINK = /^(?:https?:|mailto:)/i;

/** A book's page is a contents list when nearly all its words are links inside the book. */
const FEWEST_CONTENTS_LINKS = 3;
const CONTENTS_SHARE = 0.8;

/** Pages that every book has around its text: they come from the program, not from the story. */
const BOOK_PAGES = /\b(?:cover|titlepage|halftitlepage|toc)\b/;

/** LibreOffice draws a line between scenes as a wide, flat picture. */
const WIDEST_SIGN = 100;
const HIGHEST_LINE = 4;

/** A bold line longer than this is text, not a chapter's title. */
const LONGEST_TITLE = 120;

/** Takes elements out and says how many there were. */
function removeAll(body: HTMLElement, selector: string): number {
  const found = body.querySelectorAll(selector);
  for (const element of found) element.remove();
  return found.length;
}

/** Turns pictures of a line into a real line. */
function readDrawnLines(body: HTMLElement) {
  for (const picture of body.querySelectorAll('img[width][height]')) {
    const width = Number(picture.getAttribute('width'));
    const height = Number(picture.getAttribute('height'));
    if (width <= WIDEST_SIGN || height > HIGHEST_LINE) continue;
    picture.replaceWith(body.ownerDocument.createElement('hr'));
  }
}

/**
 * Takes the remarks of a Google Docs page out, before they are read as footnotes.
 *
 * @param body - the page; it changes
 * @returns how many remarks there were
 */
function removeGoogleRemarks(body: HTMLElement): number {
  const marks = body.querySelectorAll(GOOGLE_MARKS);
  const remarks = body.querySelectorAll(GOOGLE_REMARKS);
  // Each remark has a box of its own. A box with a second remark, or with the place in the text that a
  // remark belongs to, holds more than the remark, so only the remark's paragraph goes.
  for (const remark of remarks) {
    const box = remark.closest('div');
    const isOwnBox =
      box?.querySelectorAll(GOOGLE_REMARKS).length === 1 &&
      box.querySelector(GOOGLE_MARKS) === null;
    (isOwnBox ? box : (remark.closest('p') ?? remark)).remove();
  }
  for (const mark of marks) (mark.closest('sup') ?? mark).remove();
  return remarks.length;
}

/** Counts and removes what doesn't come along. */
function leaveOut(body: HTMLElement, leftOut: LeftOut) {
  leftOut.comments += removeAll(body, REMARK_MARKS);
  removeAll(body, REMARKS);
  leftOut.comments += removeGoogleRemarks(body);
  if (removeAll(body, 'del') > 0) leftOut.hasDeletedText = true;
  removeAll(body, LEFT_OUT);
  leftOut.pictures += removeAll(body, PICTURES);
}

/** Takes hidden elements out, and writes the look of every other one into its own style. */
function applyLooks(body: HTMLElement, looks: ClassLooks) {
  for (const element of body.querySelectorAll('[class], [style]')) {
    const look = lookOfElement(element, looks);
    if (look.isHidden === true) {
      element.remove();
      continue;
    }
    // A heading looks like a heading, whatever the page's style says. Word's list lines keep their
    // own style, because the paste cleaning knows them by it.
    const isWordList = /mso-list/i.test(element.getAttribute('style') ?? '');
    if (/^H[1-6]$/.test(element.tagName) || isWordList) continue;
    const style = styleText(look);
    if (style === '') element.removeAttribute('style');
    else element.setAttribute('style', style);
  }
}

/** Whether a page of a book is its cover, its title page or a list of its chapters. */
function isBookPage(body: HTMLElement): boolean {
  const boxes = [body, ...body.querySelectorAll(':scope > section, :scope > div')];
  if (boxes.some((box) => BOOK_PAGES.test(box.getAttribute('epub:type') ?? ''))) return true;
  const links = Array.from(body.querySelectorAll('a[href]')).filter(
    (link) => !WEB_LINK.test(link.getAttribute('href') ?? ''),
  );
  const lengthOf = (element: Element) => (element.textContent ?? '').replace(/\s/g, '').length;
  const linked = links.reduce((sum, link) => sum + lengthOf(link), 0);
  return links.length >= FEWEST_CONTENTS_LINKS && linked >= lengthOf(body) * CONTENTS_SHARE;
}

/** Links inside the file lead nowhere in a chapter; the reading of Japanese signs goes in brackets. */
function tidyInline(body: HTMLElement) {
  for (const link of body.querySelectorAll('a')) {
    const href = link.getAttribute('href') ?? '';
    const isFootnote = /^footnote-ref-\d+$/.test(link.id) && link.parentElement?.tagName === 'SUP';
    if (!WEB_LINK.test(href) && !isFootnote) link.replaceWith(...Array.from(link.childNodes));
  }
  for (const reading of body.querySelectorAll('rt')) {
    reading.replaceWith(` (${reading.textContent ?? ''})`);
  }
}

/** The level of the heading a page starts with, or 0. */
function firstLevel(blocks: Element[]): number {
  const first = blocks.find((block) => (block.textContent ?? '').trim() !== '');
  return Number(/^H([1-6])$/.exec(first?.tagName ?? '')?.[1] ?? 0);
}

/**
 * Many books keep Heading 1 for their title and start each chapter, in a page of its own, with a
 * smaller heading. The level that most pages start with is the level of a chapter; a page that
 * starts with it, or with a larger one, starts a chapter.
 */
function raiseChapterHeadings(pages: Element[][]) {
  const levels = pages.map(firstLevel);
  const countOf = (level: number) => levels.filter((found) => found === level).length;
  const chapterLevel = [1, 2, 3, 4, 5, 6].reduce((best, level) =>
    countOf(level) > countOf(best) ? level : best,
  );
  const hasHeadings = levels.some((level) => level > 0);
  pages.forEach((blocks, index) => {
    const level = levels[index] ?? 0;
    const first = blocks.findIndex((block) => (block.textContent ?? '').trim() !== '');
    const line = blocks[first];
    // Some programs write a book without headings; then a short bold line at the top is one.
    const isTitle = hasHeadings ? level > 1 && level <= chapterLevel : isBoldLine(line);
    if (line === undefined || !isTitle) return;
    const heading = line.ownerDocument.createElement('h1');
    heading.append(...Array.from(line.childNodes));
    blocks[first] = heading;
  });
}

/** Whether a paragraph is short and bold from its first word to its last. */
function isBoldLine(line: Element | undefined): boolean {
  const words = (line?.textContent ?? '').trim();
  if (line?.tagName !== 'P' || words.length > LONGEST_TITLE) return false;
  const isBold = (element: Element) =>
    /^(?:B|STRONG)$/.test(element.tagName) ||
    /font-weight:\s*(?:bold|700)/.test(element.getAttribute('style') ?? '');
  if (isBold(line)) return true;
  const parts = Array.from(line.childNodes).filter((node) => node.textContent?.trim() !== '');
  return parts.every((node) => node.nodeType === Node.ELEMENT_NODE && isBold(node as Element));
}

/** Opens a page without showing it. */
function openPage(page: WebPage): OpenPage & { isAside: boolean; ownStyles: string[] } {
  const document = new DOMParser().parseFromString(page.html, 'text/html');
  const ownStyles = Array.from(
    document.querySelectorAll('style'),
    (style) => style.textContent ?? '',
  );
  return { name: page.name, body: document.body, isAside: page.isAside, ownStyles };
}

/** The notes in one list, as the Word reader writes them. */
function noteList(notes: string[], document: Document): Element[] {
  if (notes.length === 0) return [];
  const list = document.createElement('ol');
  notes.forEach((note, index) => {
    const item = document.createElement('li');
    item.id = `footnote-${index + 1}`;
    item.append(note);
    list.append(item);
  });
  return [list];
}

/**
 * Reads the pages.
 *
 * @param pages - the pages in reading order
 * @param styles - the book's style sheets
 * @returns the text as HTML, not cleaned yet, and what was left out
 */
export function pagesHtml(pages: WebPage[], styles: string[]): { html: string; leftOut: LeftOut } {
  const leftOut: LeftOut = { ...nothingLeftOut };
  const opened = pages.map(openPage);
  const bookLooks = classLooks(styles);
  // Step 1: what doesn't belong to the text goes, and every page says its own look.
  for (const { body, ownStyles } of opened) {
    readDrawnLines(body);
    leaveOut(body, leftOut);
    applyLooks(body, classLooks(ownStyles, bookLooks));
  }
  // Step 2: the notes, while every page still has its links.
  const isBook = opened.length > 1;
  const isLeftOut = opened.map(({ body }) => isBook && isBookPage(body));
  const notes = takeFootnotes(opened);
  // Step 3: pages beside the reading order held notes or a cover; contents lists go too.
  const read = opened.filter(({ isAside }, index) => !isAside && isLeftOut[index] !== true);
  const blocks = read.map(({ body }) => {
    tidyInline(body);
    return pageBlocks(body);
  });
  if (isBook) raiseChapterHeadings(blocks);
  // Step 4: one page with everything in a row.
  const whole = new DOMParser().parseFromString('', 'text/html');
  whole.body.append(...blocks.flat(), ...noteList(notes, whole));
  return { html: whole.body.innerHTML, leftOut };
}
