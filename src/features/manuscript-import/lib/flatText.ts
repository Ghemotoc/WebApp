/**
 * Collects a manuscript paragraph by paragraph and writes it as plain HTML (story S1-E3-32).
 *
 * OpenDocument and RTF files don't nest their text the way HTML does, so their readers hand over one
 * paragraph after another, each with what it is: a heading, a quote, a list item or a scene break.
 * The HTML that comes out has the same shape as the Word reader's, footnotes included, so the page
 * cleans and cuts all of them in the same way (manuscriptSections.ts, footnotePlaces.ts).
 * Who calls it: readOpenDocument.ts and rtfText.ts. What it calls: paragraphBorders.ts.
 */
import { MAXIMUM_TEXT_BYTES } from './importLimits';
import { ManuscriptProblem } from './manuscriptFile';
import {
  breakPlaceOf,
  noBorders,
  type BreakPlace,
  type ParagraphBorders,
} from './paragraphBorders';

/** How some words look and where they lead. */
export interface WordsLook {
  isBold: boolean;
  isItalic: boolean;
  /** An address, escaped for HTML, or ''. */
  link: string;
}

/** What a paragraph is. */
export interface ParagraphKind {
  /** 1 to 6 for a heading, 0 for ordinary text. */
  headingLevel: number;
  isQuote: boolean;
  /** An empty paragraph with a line drawn through it. */
  isSceneBreak: boolean;
  /** Its borders: a single line above or below it parts two scenes. */
  borders: ParagraphBorders;
  /** Its place in a list, or null. */
  list: { level: number; isNumbered: boolean; startsItem: boolean } | null;
}

/** Ordinary text. */
export const plainParagraph: ParagraphKind = {
  headingLevel: 0,
  isQuote: false,
  isSceneBreak: false,
  borders: noBorders,
  list: null,
};

/** A scene break as HTML; sectionBlocks.ts turns it into the editor's own. */
const SCENE_BREAK = '<p>* * *</p>';

/** A paragraph while it is filled. */
export interface FlatParagraph {
  kind: ParagraphKind;
  pieces: { html: string; look: WordsLook | null }[];
}

/** Lists inside lists go no deeper than this; a hostile file could ask for thousands. */
const DEEPEST_LIST = 6;

/** The addresses a link may lead to; the editor checks them again. */
const WEB_LINK = /^(?:https?:|mailto:)/i;

/** Puts the marks of some words around them. */
function markedWords(html: string, look: WordsLook): string {
  let marked = html;
  if (look.isItalic) marked = `<em>${marked}</em>`;
  if (look.isBold) marked = `<strong>${marked}</strong>`;
  return WEB_LINK.test(look.link) ? `<a href="${look.link}">${marked}</a>` : marked;
}

/** The words of a paragraph with their marks. */
function wordsOf({ kind, pieces }: FlatParagraph): string {
  const isHeading = kind.headingLevel > 0;
  // A heading is bold by itself, and often italic by its style; only some italic words in it count.
  const isItalicStyle =
    isHeading && pieces.every(({ look, html }) => html.trim() === '' || look?.isItalic !== false);
  return pieces
    .map(({ html, look }) => {
      if (look === null) return html;
      const isItalic = look.isItalic && !isItalicStyle;
      return markedWords(html, { ...look, isItalic, isBold: look.isBold && !isHeading });
    })
    .join('');
}

/** Writes list items that follow each other as lists inside lists. */
class ListWriter {
  private readonly open: string[] = [];
  html = '';

  /** Adds a paragraph of a list. */
  add(words: string, list: NonNullable<ParagraphKind['list']>) {
    const level = Math.min(Math.max(list.level, 1), DEEPEST_LIST);
    const tag = list.isNumbered ? 'ol' : 'ul';
    if (!list.startsItem && this.open.length > 0) {
      this.html += `<p>${words}</p>`;
      return;
    }
    while (this.open.length > level) this.close();
    if (this.open.length === level && this.open.at(-1) !== tag) this.close();
    if (this.open.length === level) this.html += '</li><li>';
    while (this.open.length < level) {
      this.open.push(tag);
      this.html += `<${tag}><li>`;
    }
    this.html += `<p>${words}</p>`;
  }

  /** Ends the innermost list. */
  private close() {
    this.html += `</li></${this.open.pop() ?? 'ul'}>`;
  }

  /** Ends every list. */
  end() {
    while (this.open.length > 0) this.close();
  }
}

/** Writes blocks in their order: an open list ends before the next block outside it. */
class BlockWriter {
  private readonly written: string[] = [];
  private list: ListWriter | null = null;

  /** Adds a paragraph with its words; an empty one only counts as a scene break. */
  add(words: string, kind: ParagraphKind) {
    const hasWords = words.trim() !== '';
    if (hasWords && kind.list !== null && kind.headingLevel === 0) {
      this.list ??= new ListWriter();
      this.list.add(words, kind.list);
    } else if (hasWords || kind.isSceneBreak) this.addBlock(blockHtml(words, kind));
  }

  /** Adds a block that stands outside any list. */
  addBlock(html: string) {
    this.list?.end();
    this.written.push(this.list?.html ?? '', html);
    this.list = null;
  }

  /** Ends the last list and returns everything. */
  finish(): string {
    this.addBlock('');
    return this.written.join('');
  }
}

/** A footnote, and the paragraph it belongs to. */
interface FlatNote {
  html: string;
  paragraph: FlatParagraph;
}

/** A manuscript while it is read. */
export class FlatText {
  private readonly paragraphs: FlatParagraph[] = [];
  private readonly notes: FlatNote[] = [];
  private size = 0;

  /**
   * Starts a paragraph. Its place is taken now, so a text box inside it comes after it.
   *
   * @param kind - what it is; a reader may change it until the end
   * @returns the paragraph, to be filled with addWords() and addNote()
   */
  startParagraph(kind: ParagraphKind): FlatParagraph {
    const paragraph: FlatParagraph = { kind, pieces: [] };
    this.paragraphs.push(paragraph);
    return paragraph;
  }

  /** Counts what the file gives: a small file can name one long address thousands of times. */
  private count(text: string) {
    this.size += text.length;
    if (this.size > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
  }

  /**
   * Adds words to a paragraph.
   *
   * @param paragraph - from startParagraph()
   * @param html - the words, escaped
   * @param look - their marks
   */
  addWords(paragraph: FlatParagraph, html: string, look: WordsLook) {
    this.count(html + look.link);
    const last = paragraph.pieces.at(-1);
    const isSameLook =
      last?.look?.isBold === look.isBold &&
      last.look.isItalic === look.isItalic &&
      last.look.link === look.link;
    if (last !== undefined && isSameLook) last.html += html;
    else paragraph.pieces.push({ html, look: { ...look } });
  }

  /**
   * Adds a footnote where it belongs, in the shape footnotePlaces.ts knows.
   *
   * @param paragraph - from startParagraph()
   * @param html - the note's words, escaped
   */
  addNote(paragraph: FlatParagraph, html: string) {
    if (html.trim() === '') return;
    this.count(html);
    this.notes.push({ html, paragraph });
    const id = this.notes.length;
    paragraph.pieces.push({
      html: `<sup><a href="#footnote-${id}" id="footnote-ref-${id}">${id}</a></sup>`,
      look: null,
    });
  }

  /** Where the line of a paragraph parts two scenes. A line at a heading is decoration. */
  private breakPlaceAt(index: number): BreakPlace {
    const bordersAt = (place: number) => {
      const kind = this.paragraphs[place]?.kind;
      return kind !== undefined && kind.headingLevel > 0 ? noBorders : kind?.borders;
    };
    return breakPlaceOf(bordersAt(index) ?? noBorders, bordersAt(index - 1), bordersAt(index + 1));
  }

  /**
   * The whole manuscript as HTML, its notes in one list at the end.
   *
   * @throws ManuscriptProblem 'tooLong'
   */
  toHtml(): string {
    const blocks = new BlockWriter();
    for (const [index, paragraph] of this.paragraphs.entries()) {
      const breakPlace = this.breakPlaceAt(index);
      if (breakPlace === 'before') blocks.addBlock(SCENE_BREAK);
      blocks.add(wordsOf(paragraph), paragraph.kind);
      if (breakPlace === 'after') blocks.addBlock(SCENE_BREAK);
    }
    // The marks around the words count too: one letter can get fifty letters of HTML.
    const html = blocks.finish() + noteList(this.notes);
    if (html.length > MAXIMUM_TEXT_BYTES) throw new ManuscriptProblem('tooLong');
    return html;
  }
}

/** A paragraph outside a list as HTML. */
function blockHtml(words: string, kind: ParagraphKind): string {
  const sceneBreak = kind.isSceneBreak ? SCENE_BREAK : '';
  if (words.trim() === '') return sceneBreak;
  if (kind.headingLevel > 0) {
    const tag = `h${Math.min(kind.headingLevel, 6)}`;
    return `${sceneBreak}<${tag}>${words}</${tag}>`;
  }
  if (kind.isQuote) return `${sceneBreak}<blockquote><p>${words}</p></blockquote>`;
  return `${sceneBreak}<p>${words}</p>`;
}

/** The notes in one list, as the Word reader writes them. A note goes with its emptied paragraph. */
function noteList(notes: FlatNote[]): string {
  const items = notes.map(({ html, paragraph }, index) =>
    paragraph.pieces.length === 0 ? '' : `<li id="footnote-${index + 1}"><p>${html}</p></li>`,
  );
  const list = items.join('');
  return list === '' ? '' : `<ol>${list}</ol>`;
}
