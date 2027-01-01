/**
 * Reads what an OpenDocument file's styles say about the text (story S1-E3-32).
 *
 * OpenDocument never writes "bold" in the text itself. It names a style, and the style, or the one
 * it is based on, says bold, italic or hidden.
 * Who calls it: readOpenDocument.ts. What it calls: xmlPieces.ts.
 */
import { attributeOf, xmlPieces } from './xmlPieces';

/** What a style says; null when it says nothing, so the style it is based on decides. */
export interface StyleLook {
  isBold: boolean | null;
  isItalic: boolean | null;
  isHidden: boolean | null;
}

/** A style as the file writes it. */
interface WrittenStyle extends StyleLook {
  name: string;
  basedOn: string;
  /** Its name for people, such as "Heading 1". */
  shownName: string;
}

/** What the reader asks about a style. */
export interface OpenStyle extends StyleLook {
  isQuote: boolean;
  /** An empty paragraph with this style is a line across the page. */
  isDrawnLine: boolean;
}

/** The names of quote styles in LibreOffice, Google Docs and Word. */
const QUOTE_NAMES = /^(?:Quotations|Quote|Intense Quote|Block Quotation|Block Text)$/;

/** The style LibreOffice gives to an empty paragraph with a line under it. */
const LINE_NAME = 'Horizontal Line';

/** A look that says nothing. */
const silentLook: StyleLook = { isBold: null, isItalic: null, isHidden: null };

/** Turns a file's own name into the one people see: "Heading_20_1" is "Heading 1". */
function shownNameOf(name: string): string {
  return name.replace(/_20_/g, ' ');
}

/** What the text properties of a style say. */
function lookOf(attributes: string): StyleLook {
  const weight = attributeOf(attributes, 'fo:font-weight');
  const slant = attributeOf(attributes, 'fo:font-style');
  const display = attributeOf(attributes, 'text:display');
  return {
    isBold: weight === '' ? null : weight === 'bold' || Number(weight) >= 600,
    isItalic: slant === '' ? null : slant !== 'normal',
    isHidden: display === '' ? null : display === 'none',
  };
}

/** Every style of a file, with the look it ends up with. */
export class OpenDocumentStyles {
  private readonly styles = new Map<string, WrittenStyle>();
  /** The levels of each list style that count with numbers. */
  private readonly numberedLevels = new Map<string, Set<string>>();
  private readonly answers = new Map<string, OpenStyle>();

  /**
   * Reads the styles of one part of the file.
   *
   * @param xml - styles.xml or content.xml
   */
  read(xml: string) {
    let style: WrittenStyle | null = null;
    let listName = '';
    for (const piece of xmlPieces(xml)) {
      if (piece.kind !== 'start') continue;
      const { name, attributes } = piece;
      // The text starts here, and it defines no styles.
      if (name === 'office:body') return;
      if (name === 'style:style') style = this.addStyle(attributes);
      else if (name === 'style:text-properties' && style !== null) {
        Object.assign(style, lookOf(attributes));
      } else if (name === 'text:list-style') {
        listName = attributeOf(attributes, 'style:name');
        // A list's own letters (the font of its bullets) say nothing about the style before it.
        style = null;
      } else if (name === 'text:list-level-style-number')
        this.addNumberedLevel(listName, attributes);
      else if (
        /^(?:style:default-style|style:master-page|style:page-layout|text:outline-style|number:.+-style)$/.test(
          name,
        )
      ) {
        // What follows belongs to a page or to every text, not to the style before it.
        style = null;
      }
    }
  }

  /** Remembers a style. */
  private addStyle(attributes: string): WrittenStyle {
    const name = attributeOf(attributes, 'style:name');
    const shownName = attributeOf(attributes, 'style:display-name') || shownNameOf(name);
    const basedOn = attributeOf(attributes, 'style:parent-style-name');
    const style = { ...silentLook, name, shownName, basedOn };
    this.styles.set(`${attributeOf(attributes, 'style:family')} ${name}`, style);
    return style;
  }

  /** Remembers that a level of a list style counts. A level without a number format doesn't. */
  private addNumberedLevel(listName: string, attributes: string) {
    if (attributeOf(attributes, 'style:num-format') === '') return;
    const levels = this.numberedLevels.get(listName) ?? new Set<string>();
    levels.add(attributeOf(attributes, 'text:level'));
    this.numberedLevels.set(listName, levels);
  }

  /** Whether a list with this style counts at this level. */
  isNumbered(listName: string, level: number): boolean {
    return this.numberedLevels.get(listName)?.has(String(level)) === true;
  }

  /**
   * What a style says, together with the styles it is based on.
   *
   * @param family - "paragraph", "text" or "section"
   * @param name - the style's name in the file
   * @returns its look; a style the file doesn't have says nothing
   */
  styleOf(family: string, name: string): OpenStyle {
    const key = `${family} ${name}`;
    const known = this.answers.get(key);
    if (known !== undefined) return known;
    const answer: OpenStyle = { ...silentLook, isQuote: false, isDrawnLine: false };
    // Go up from style to style; the nearest word counts. A broken file can lead in a circle.
    const passed = new Set<string>();
    for (let next = key; !passed.has(next);) {
      passed.add(next);
      const style = this.styles.get(next);
      if (style === undefined) break;
      answer.isBold ??= style.isBold;
      answer.isItalic ??= style.isItalic;
      answer.isHidden ??= style.isHidden;
      answer.isQuote ||= QUOTE_NAMES.test(style.shownName);
      answer.isDrawnLine ||= style.shownName === LINE_NAME;
      next = `${family} ${style.basedOn}`;
    }
    this.answers.set(key, answer);
    return answer;
  }
}
