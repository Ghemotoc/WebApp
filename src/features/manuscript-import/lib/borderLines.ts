/**
 * Keeps the line that Word makes from "---" between two scenes (story S1-E3-38).
 *
 * When a writer types ---, ===, ___ or *** and presses Enter, Word takes the signs away and gives
 * the paragraph above a border along its bottom. The Word reader drops borders, so the scenes ran
 * together. Here each such line becomes a paragraph "* * *", which the editor knows as a scene break.
 *
 * What stays out: a line under a heading or a title, which is decoration, and a paragraph with more
 * than one border, which is a box or a quote.
 * Who calls it: readWordFile.ts. What it calls: nothing.
 */

/** A paragraph of its own with the scene break as words. */
const BREAK_PARAGRAPH = '<w:p><w:r><w:t>* * *</w:t></w:r></w:p>';

/**
 * The tags that matter: a paragraph, its borders or its older look starts or ends, its style, and
 * one side of a border. pPrChange holds how the paragraph looked before a tracked change.
 */
const PARAGRAPH_TAGS =
  /<\/?w:(?:p|pBdr|pPrChange)(?=[\s>/])[^>]*>|<w:(?:pStyle|top|bottom|left|right|start|end)\b[^>]*>/g;

/**
 * The styles whose border is no line of ours: titles, by the names Word gives them in every language,
 * and LibreOffice's line, which drawnLines.ts already turns into a scene break.
 */
const TITLE_STYLE = /^(?:heading \d|title|subtitle|horizontal line)$/i;

/** Where the line of a paragraph is drawn. */
type LineSide = 'top' | 'bottom';

/** A paragraph of the file, with what was read about its borders. */
interface BorderedParagraph {
  start: number;
  end: number;
  /** How many paragraphs it stands in: a text box holds paragraphs inside a paragraph. */
  depth: number;
  isTitle: boolean;
  /** The sides that have a border, each with its tag. */
  borders: Map<string, string>;
}

/** The value of a tag such as <w:bottom w:val="single"/>. */
function valueOf(tag: string): string {
  return /w:val="([^"]*)"/.exec(tag)?.[1] ?? '';
}

/** The IDs of the styles for headings and titles; a Romanian Word writes "Titlu1" for "heading 1". */
function titleStyles(styles: string): Set<string> {
  const titles = new Set<string>();
  for (const style of styles.split(/(?=<w:style\b)/)) {
    const id = /^<w:style\b[^>]*w:styleId="([^"]*)"/.exec(style)?.[1];
    const name = valueOf(/<w:name\b[^>]*>/.exec(style)?.[0] ?? '');
    if (id !== undefined && TITLE_STYLE.test(name)) titles.add(id);
  }
  return titles;
}

/** Reads the file tag by tag and lists its paragraphs in the order they start. */
class ParagraphReader {
  readonly paragraphs: BorderedParagraph[] = [];
  private readonly openParagraphs: BorderedParagraph[] = [];
  private isInBorders = false;
  private isInOlderLook = false;

  constructor(private readonly titles: Set<string>) {}

  /** Reads one tag at its place in the text. */
  read(tag: string, place: number) {
    const name = /^<\/?w:(\w+)/.exec(tag)?.[1] ?? '';
    const isOpening = !tag.startsWith('</') && !tag.endsWith('/>');
    if (name === 'pPrChange') this.isInOlderLook = isOpening;
    else if (this.isInOlderLook) return;
    else if (name === 'pBdr') this.isInBorders = isOpening;
    else if (name === 'p') this.readParagraph(tag, place, isOpening);
    else this.readDetail(name, tag);
  }

  /** Opens or closes a paragraph. One that closes itself has no border and no words. */
  private readParagraph(tag: string, place: number, isOpening: boolean) {
    if (isOpening) {
      const depth = this.openParagraphs.length;
      const paragraph = { start: place, end: place, depth, isTitle: false, borders: new Map() };
      this.paragraphs.push(paragraph);
      this.openParagraphs.push(paragraph);
    } else if (tag.startsWith('</')) {
      const closed = this.openParagraphs.pop();
      if (closed !== undefined) closed.end = place + tag.length;
    }
  }

  /** Notes the style of the open paragraph, or one side of its border. */
  private readDetail(name: string, tag: string) {
    const paragraph = this.openParagraphs.at(-1);
    if (paragraph === undefined) return;
    if (name === 'pStyle') paragraph.isTitle = this.titles.has(valueOf(tag));
    else if (this.isInBorders && !/^(?:nil|none|)$/.test(valueOf(tag))) {
      paragraph.borders.set(name, tag);
    }
  }
}

/** The one side a paragraph has a line on, or null for no line, a box or a title. */
function lineSideOf(paragraph: BorderedParagraph): LineSide | null {
  if (paragraph.isTitle || paragraph.borders.size !== 1) return null;
  if (paragraph.borders.has('bottom')) return 'bottom';
  return paragraph.borders.has('top') ? 'top' : null;
}

/** Whether two neighbors share one line: Word draws it once around paragraphs with the same border. */
function shareLine(one: BorderedParagraph, other: BorderedParagraph | undefined): boolean {
  const side = lineSideOf(one);
  if (side === null || other === undefined || lineSideOf(other) !== side) return false;
  return one.depth === other.depth && one.borders.get(side) === other.borders.get(side);
}

/** The places in the text where a scene break belongs, in order. */
function breakPlaces(paragraphs: BorderedParagraph[]): number[] {
  const places = paragraphs.flatMap((paragraph, index) => {
    const side = lineSideOf(paragraph);
    // A line above is drawn over the first paragraph of a group, a line below under the last one.
    const neighbor = side === 'top' ? paragraphs[index - 1] : paragraphs[index + 1];
    if (side === null || shareLine(paragraph, neighbor)) return [];
    return [side === 'top' ? paragraph.start : paragraph.end];
  });
  return places.toSorted((one, other) => one - other);
}

/**
 * Writes a paragraph "* * *" where Word draws a line between two paragraphs.
 *
 * @param mainText - the document part of the Word file
 * @param styles - the file's styles part, or '' without one
 * @returns the document part with those breaks as words
 */
export function withBorderLinesAsText(mainText: string, styles: string): string {
  // Step 1: list the paragraphs with their borders.
  const reader = new ParagraphReader(titleStyles(styles));
  for (const match of mainText.matchAll(PARAGRAPH_TAGS)) reader.read(match[0], match.index);
  // Step 2: copy the text, with a break at each place.
  let written = '';
  let copiedTo = 0;
  for (const place of breakPlaces(reader.paragraphs)) {
    written += mainText.slice(copiedTo, place) + BREAK_PARAGRAPH;
    copiedTo = place;
  }
  return written + mainText.slice(copiedTo);
}
