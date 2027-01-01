/**
 * Finds the footnotes of a web page or a book and puts them where they belong (story S1-E3-32).
 *
 * In a web page a footnote is a small link, such as "[1]", to a line near the end, and that line
 * links back. Books often keep the lines in a page of their own. Each note becomes the shape the
 * Word reader writes, which footnotePlaces.ts knows; the lines themselves go.
 * Who calls it: pagesHtml.ts. What it calls: partPath.ts.
 */
import { partPath } from './partPath';

/** A page while it is read. */
export interface OpenPage {
  name: string;
  body: HTMLElement;
}

/** A link to a note, and the line that holds the note. */
interface FoundNote {
  mark: Element;
  line: Element;
  /** The line's words, without its number and the link back. */
  words: string;
}

/** What a link to a note looks like: 1, [1], (a), *, †. */
const NOTE_MARK = /^[[(]?(?:\d{1,4}|[a-z]|[ivx]{1,5}|[*†‡§¶#]{1,4})[\])]?[.:]?$/i;

/** A box with more paragraphs than this holds the text, not one note. */
const MOST_NOTE_PARAGRAPHS = 20;

/** More letters in notes than any book has. A strange page can lead thousands of marks to one long
    note; the marks after this many letters stay plain numbers, and no words are lost. */
const MOST_NOTE_LETTERS = 5_000_000;

/** How books name a link to a note and the note itself. */
const MARK_TYPES = /\b(?:doc-)?noteref\b/;
const NOTE_TYPES = /\b(?:doc-)?(?:footnote|endnote|rearnote)\b/;

/** What an element says it is, in a book's words or in those for screen readers. */
function typeOf(element: Element): string {
  return `${element.getAttribute('epub:type') ?? ''} ${element.getAttribute('role') ?? ''}`;
}

/** The names an element can be linked by. */
function namesOf(element: Element): string[] {
  const name = element.tagName === 'A' ? element.getAttribute('name') : null;
  return [element.id, name ?? ''].filter((found) => found !== '');
}

/** Every place a link can lead to, and where each link leads. */
class LinkMap {
  private readonly places = new Map<string, Element>();
  private readonly pageNumbers = new Map<string, number>();
  private readonly documents = new Map<Document, number>();

  constructor(private readonly pages: OpenPage[]) {
    pages.forEach(({ name, body }, index) => {
      this.pageNumbers.set(name, index);
      this.documents.set(body.ownerDocument, index);
      for (const element of body.querySelectorAll('[id], a[name]')) {
        for (const found of namesOf(element)) {
          const key = `${index}#${found}`;
          if (!this.places.has(key)) this.places.set(key, element);
        }
      }
    });
  }

  /** The element a link leads to, inside the file. */
  target(link: Element): Element | undefined {
    const pageIndex = this.documents.get(link.ownerDocument) ?? 0;
    const href = link.getAttribute('href') ?? '';
    const hash = href.indexOf('#');
    if (hash === -1) return undefined;
    const path = partPath(this.pages[pageIndex]?.name ?? '', href.slice(0, hash));
    const page = hash === 0 ? pageIndex : this.pageNumbers.get(path);
    const name = href.slice(hash + 1);
    return this.places.get(`${page}#${name}`) ?? this.places.get(`${page}#${decoded(name)}`);
  }
}

/** A name without its "%20"s; one that isn't written that way stays as it is. */
function decoded(name: string): string {
  try {
    return decodeURIComponent(name);
  } catch {
    return name;
  }
}

/** The whole line of a note: its list item, its box or its paragraph. */
function lineOf(target: Element): Element | null {
  // A number in a contents list leads to a heading, not to a note.
  if (target.closest('h1, h2, h3, h4, h5, h6') !== null) return null;
  const item = target.closest('li, aside, dd');
  if (item !== null) return item;
  const block = target.closest('p, div');
  const box = block?.parentElement ?? null;
  return block?.tagName === 'P' && box !== null && isNoteBox(box) ? box : block;
}

/** LibreOffice and Word put each note in a box of its own, which may hold several paragraphs. */
function isNoteBox(box: Element): boolean {
  return (
    box.tagName === 'DIV' &&
    box.children.length <= MOST_NOTE_PARAGRAPHS &&
    box.querySelectorAll('a[href*="#"]').length === 1
  );
}

/** Whether a link stands at an element, or around or inside it. */
function touches(place: Element | undefined, mark: Element): boolean {
  return place !== undefined && (place.contains(mark) || mark.contains(place)) && isSmall(place);
}

/** Whether an element is a sign in a line, not a whole paragraph or page. */
function isSmall(element: Element): boolean {
  return !/^(?:P|DIV|LI|SECTION|BODY|H[1-6])$/.test(element.tagName);
}

/** The words of a line without the links back and the number in front. */
function wordsOfLine(line: Element, linksBack: Element[]): string {
  const gone = new Set<Node>(linksBack);
  const words: string[] = [];
  /** Collects the words of a node and what is in it. */
  const collect = (node: Node) => {
    if (gone.has(node)) return;
    if (node.nodeType === Node.TEXT_NODE) words.push(node.textContent ?? '');
    for (const child of node.childNodes) collect(child);
    if (/^(?:P|DIV|BR|LI)$/.test(node.nodeName)) words.push(' ');
  };
  collect(line);
  return (
    words
      .join('')
      .replace(/\s+/g, ' ')
      .trim()
      .replace(/^[[(]?(?:\d{1,4}|[*†‡§¶]{1,4})(?:[\])][.:]?|[.:])\s+/, '')
      // The number itself can be the link back; then only its full stop is left.
      .replace(/^[.:)\]]\s+/, '')
  );
}

/** Whether a link is a footnote's number or sign. */
function looksLikeMark(link: Element): boolean {
  return MARK_TYPES.test(typeOf(link)) || NOTE_MARK.test(link.textContent?.trim() ?? '');
}

/** A note, or null when its line is empty. */
function withWords(note: FoundNote): FoundNote | null {
  return note.words === '' ? null : note;
}

/** Reads one link: the note it leads to, or null when it is another kind of link. */
function noteBehind(mark: Element, map: LinkMap): FoundNote | null {
  if (!looksLikeMark(mark)) return null;
  const target = map.target(mark);
  const line = target === undefined ? null : lineOf(target);
  if (target === undefined || line === null || line.contains(mark)) return null;
  const linksBack = Array.from(line.querySelectorAll('a[href]')).filter((link) =>
    touches(map.target(link), mark),
  );
  // Without a link back, the book itself has to call it a note.
  const types = [mark, target, line].map(typeOf).join(' ');
  const isNamedNote = MARK_TYPES.test(types) || NOTE_TYPES.test(types);
  if (linksBack.length === 0 && !isNamedNote) return null;
  return withWords({ mark, line, words: wordsOfLine(line, linksBack) });
}

/**
 * Takes the notes out and leaves each one's number in the text. Changes the pages.
 *
 * @param pages - the pages in reading order, with their names and links still in them
 * @returns the words of the notes; note 1 is the first
 */
export function takeFootnotes(pages: OpenPage[]): string[] {
  const map = new LinkMap(pages);
  const found: FoundNote[] = [];
  const lines = new Set<Element>();
  let letters = 0;
  for (const { body } of pages) {
    for (const link of body.querySelectorAll('a[href*="#"]')) {
      // A link inside a note leads back to the text, so it isn't a mark itself.
      if (letters > MOST_NOTE_LETTERS || isInside(link, lines)) continue;
      const note = noteBehind(link, map);
      if (note === null) continue;
      found.push(note);
      letters += note.words.length;
      lines.add(note.line);
    }
  }
  found.forEach(({ mark }, index) => replaceMark(mark, index + 1));
  for (const line of lines) removeLine(line);
  return found.map(({ words }) => words);
}

/** Whether an element is in one of some others. */
function isInside(element: Element, others: Set<Element>): boolean {
  for (let around: Element | null = element; around !== null; around = around.parentElement) {
    if (others.has(around)) return true;
  }
  return false;
}

/** Writes a mark the way the Word reader does. */
function replaceMark(mark: Element, number: number) {
  const document = mark.ownerDocument;
  const link = document.createElement('a');
  link.setAttribute('href', `#footnote-${number}`);
  link.id = `footnote-ref-${number}`;
  link.textContent = String(number);
  const sup = document.createElement('sup');
  sup.append(link);
  const around = mark.closest('sup');
  const isAlone = around?.textContent?.trim() === mark.textContent?.trim();
  (around !== null && isAlone ? around : mark).replaceWith(sup);
}

/** Takes a note's line out, with the list, box and drawn line that only it needed. */
function removeLine(line: Element) {
  let around = line.parentElement;
  let before = line.previousElementSibling;
  line.remove();
  while (around !== null && around.tagName !== 'BODY' && isEmpty(around)) {
    const next = around.parentElement;
    before = around.previousElementSibling;
    around.remove();
    around = next;
  }
  if (before?.tagName === 'HR' && before.nextElementSibling === null) before.remove();
}

/** Whether an element holds no words. Stops at the first word, so a long list takes no time. */
function isEmpty(element: Element): boolean {
  const walker = element.ownerDocument.createTreeWalker(element, NodeFilter.SHOW_TEXT);
  while (walker.nextNode() !== null) {
    if ((walker.currentNode.textContent ?? '').trim() !== '') return false;
  }
  return true;
}
