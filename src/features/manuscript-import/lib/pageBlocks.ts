/**
 * Writes a web page as one row of paragraphs, headings, lists and quotes (story S1-E3-32).
 *
 * Web pages keep their text in boxes inside boxes, some put words in no paragraph at all, and older
 * ones part paragraphs with two line breaks. Chapters can only be found in a flat row.
 * Who calls it: pagesHtml.ts. What it calls: pageStyles.ts for the look of a box, which its
 * paragraphs take over.
 */
import { lookOfCss, styleText, type PageLook } from './pageStyles';

/** Elements that are kept as they are, with what is in them. */
const KEPT = /^(?:H[1-6]|UL|OL|HR)$/;

/** Elements that stand on lines of their own. */
const BLOCKS =
  'address, article, aside, blockquote, caption, center, dd, details, div, dl, dt, fieldset, figcaption, figure, footer, form, h1, h2, h3, h4, h5, h6, header, hgroup, hr, li, main, ol, p, pre, section, summary, table, tbody, td, tfoot, th, thead, tr, ul';

/** Word's own list paragraphs, which the paste cleaning turns into lists later. */
function isWordListLine(element: Element): boolean {
  return /MsoListParagraph/i.test(element.className) || /mso-list/i.test(styleOf(element));
}

/** An element's style attribute. */
function styleOf(element: Element): string {
  return element.getAttribute('style') ?? '';
}

/** Whether a node is an element, in a page that isn't on the screen. */
function isElement(node: Node): node is Element {
  return node.nodeType === Node.ELEMENT_NODE;
}

/** Flattens one page. */
class PageFlattener {
  readonly blocks: Element[] = [];
  /** Every block, and every element around one. */
  private readonly holders = new Set<Node>();

  constructor(
    private readonly document: Document,
    body: Element,
  ) {
    for (const block of body.querySelectorAll(BLOCKS)) {
      // Stops at the first element that is known, so each one is visited once.
      for (let node: Node | null = block; node !== null && !this.holders.has(node);) {
        this.holders.add(node);
        node = node.parentNode;
      }
    }
  }

  /** Reads what is in a box. */
  readBox(box: Element, look: PageLook) {
    let line: Node[] = [];
    for (const node of Array.from(box.childNodes)) {
      if (this.holders.has(node) && isElement(node)) {
        this.addParagraphs(line, look);
        line = [];
        this.readBlock(node, look);
      } else line.push(node);
    }
    this.addParagraphs(line, look);
  }

  /** Reads one block. */
  private readBlock(block: Element, lookAround: PageLook) {
    const look = { ...lookAround, ...markLook(block), ...lookOfCss(styleOf(block)) };
    if (KEPT.test(block.tagName) || isWordListLine(block)) this.blocks.push(block);
    else if (block.tagName === 'BLOCKQUOTE') this.addQuote(block, look);
    else if (block.tagName === 'PRE') {
      keepLineEnds(block);
      this.addParagraphs(Array.from(block.childNodes), look);
    } else this.readBox(block, look);
  }

  /** A quote keeps its paragraphs together. */
  private addQuote(block: Element, look: PageLook) {
    const inside = new PageFlattener(this.document, block);
    inside.readBox(block, look);
    if (inside.blocks.length === 0) return;
    const quote = this.document.createElement('blockquote');
    quote.append(...inside.blocks);
    this.blocks.push(quote);
  }

  /** Puts a row of words and marks into paragraphs; two line breaks start a new one. */
  private addParagraphs(nodes: Node[], look: PageLook) {
    let words: Node[] = [];
    let breaks: Node[] = [];
    /** Ends the paragraph. */
    const end = () => {
      if (words.some((node) => (node.textContent ?? '').trim() !== '')) {
        const paragraph = this.document.createElement('p');
        const style = styleText(look);
        if (style !== '') paragraph.setAttribute('style', style);
        paragraph.append(...words);
        this.blocks.push(paragraph);
      }
      words = [];
    };
    for (const node of nodes) {
      const isBlank = node.nodeType !== Node.ELEMENT_NODE && (node.textContent ?? '').trim() === '';
      if (node.nodeName === 'BR' || (breaks.length > 0 && isBlank)) {
        breaks.push(node);
        continue;
      }
      if (breaks.filter(({ nodeName }) => nodeName === 'BR').length >= 2) end();
      else words.push(...breaks);
      breaks = [];
      words.push(node);
    }
    end();
  }
}

/** What an element such as <b> around whole paragraphs says about them. */
function markLook(element: Element): PageLook {
  if (/^(?:B|STRONG)$/.test(element.tagName)) return { isBold: true };
  return /^(?:I|EM)$/.test(element.tagName) ? { isItalic: true } : {};
}

/** Typed text keeps its lines: each line end becomes a line break. */
function keepLineEnds(block: Element) {
  const { ownerDocument: document } = block;
  const walker = document.createTreeWalker(block, NodeFilter.SHOW_TEXT);
  const texts: Node[] = [];
  for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) texts.push(node);
  for (const text of texts) {
    const lines = (text.textContent ?? '').split(/\r?\n/);
    const pieces = lines.flatMap((line, index) =>
      index === 0 ? [line] : [document.createElement('br'), line],
    );
    (text as ChildNode).replaceWith(...pieces);
  }
}

/**
 * Flattens a page.
 *
 * @param body - the page's body, cleaned by pagesHtml.ts; its elements move out of it
 * @returns its blocks in order
 */
export function pageBlocks(body: HTMLElement): Element[] {
  const flattener = new PageFlattener(body.ownerDocument, body);
  flattener.readBox(body, {});
  return joinLists(flattener.blocks);
}

/**
 * LibreOffice writes a list inside a list as three lists after each other, the middle one without an
 * item around it. Joined again, the inner list belongs to the item before it.
 */
function joinLists(blocks: Element[]): Element[] {
  const joined: Element[] = [];
  for (const block of blocks) {
    const before = joined.at(-1);
    if (block.tagName === 'UL' && before?.tagName === 'UL') {
      before.append(...Array.from(block.childNodes));
    } else joined.push(block);
  }
  for (const list of joined.filter(({ tagName }) => /^[OU]L$/.test(tagName))) {
    for (const inner of list.querySelectorAll('ul > ul, ul > ol, ol > ul, ol > ol')) {
      const item = inner.previousElementSibling;
      if (item?.tagName === 'LI') item.append(inner);
    }
  }
  return joined;
}
