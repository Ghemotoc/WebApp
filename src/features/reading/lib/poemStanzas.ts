/**
 * poemStanzas: a rehype plugin that draws a poem as stanzas and lines (bundle MUST-2;
 * IDEA-20261106-1).
 *
 * Every top-level paragraph of a poem is a stanza: it becomes a group for screen readers ("Stanza
 * 2") and its lines, split at each line break, each become a block of their own
 * (<span class="tmc-poem-line">), so a screen reader reads each line as a line and a long line
 * wraps under a hanging indent instead of losing its shape (the `.tmc-poem` styles in
 * src/styles/index.css). A line break written as a plain new line (older or imported text) counts
 * too. Paragraphs that hold a picture or a card are left alone, and so are lists, quotes and
 * headings. Nothing is added from the text itself: only the element names the chapter already
 * allows, plus the line spans this plugin makes.
 * Indents (LAYOUTS-4, board B17): the spaces a line starts with (stored as non-breaking spaces,
 * four a step) become a class, `tmc-poem-indent-1` to `-4`, so a wrapped line hangs under the
 * line's own start. In a centred poem the spaces simply go: centring ignores indents (board D15).
 * Line numbers (board B17, the kit's `.ln[data-n]`, NEWLOOK-5b): every fifth line with words gets
 * `data-line-number`, which the styles draw small and muted in the margin; empty lines and wrapped
 * parts of a line don't count, and a poem title inside the chapter (h3) starts the count again.
 * Readers see them only when the writer switched them on in the editor's "This poem" box
 * (board D15, NEWLOOK-7b: chapters.show_line_numbers), so they are off unless asked for.
 * Who uses it: ChapterText (src/features/reading/components/), for chapters whose is_poem is true.
 */
import type { Element, ElementContent, Root } from 'hast';

/** What the plugin needs. */
export interface PoemStanzasOptions {
  /** The stanza's name for screen readers, from its number (1 for the first). */
  stanzaLabel: (number: number) => string;
  /** True for a centred poem (LAYOUTS-4): indents are left out. */
  isCentred?: boolean;
  /** True when every fifth line carries its number (board D15's Line numbers switch). */
  hasLineNumbers?: boolean;
}

/** Spaces in one indent step, as the editor writes them (poemCommands.ts). */
const SPACES_PER_STEP = 4;

/** The most indent steps a line can have. */
const MOST_STEPS = 4;

/** Every how many lines a number shows in the margin (board B17: 5, 10, …). */
const NUMBER_EVERY = 5;

/** True for a picture or card image, which keeps its paragraph as a block (ChapterText). */
function isMedia(child: ElementContent): boolean {
  return child.type === 'element' && child.tagName === 'img';
}

/** One line of a stanza as its own block. */
function lineElement(children: ElementContent[]): Element {
  return {
    type: 'element',
    tagName: 'span',
    properties: { className: ['tmc-poem-line'] },
    children,
  };
}

/**
 * Splits a stanza's content into lines at each <br> and each plain new line.
 *
 * @param children - the paragraph's content
 * @returns one line element per line, in order (an empty line stays, as an empty line)
 */
export function splitPoemLines(children: ElementContent[]): Element[] {
  const lines: Element[] = [];
  let current: ElementContent[] = [];
  /** Closes the line being built and starts the next. */
  const endLine = () => {
    lines.push(lineElement(current));
    current = [];
  };
  let afterBreak = false;
  for (const child of children) {
    // Step 1: a <br> ends the line.
    if (child.type === 'element' && child.tagName === 'br') {
      endLine();
      afterBreak = true;
      continue;
    }
    // Step 2: anything that isn't plain text (bold, italic, a link) joins the line as it is.
    if (child.type !== 'text') {
      current.push(child);
      afterBreak = false;
      continue;
    }
    // Step 3: Markdown writes the new line that follows a <br> as text; it belongs to the break.
    const text = afterBreak ? child.value.replace(/^\n/, '') : child.value;
    afterBreak = false;
    // Step 4: a plain new line inside the text (older or imported text) starts a line too.
    text.split('\n').forEach((piece, index) => {
      if (index > 0) endLine();
      if (piece !== '') current.push({ type: 'text', value: piece });
    });
  }
  endLine();
  return lines;
}

/**
 * Turns the spaces a line starts with into its indent class (or drops them in a centred poem).
 * Any indent counts as at least one step, so two pasted spaces still show.
 *
 * @param line - one line element from splitPoemLines()
 * @param isCentred - true for a centred poem
 * @returns nothing; the line is changed in place
 */
export function applyLineIndent(line: Element, isCentred: boolean): void {
  // Step 1: the spaces at the start of the line's first text.
  const first = line.children[0];
  if (first?.type !== 'text') return;
  const leading = /^[ \u00a0]+/.exec(first.value)?.[0].length ?? 0;
  if (leading === 0) return;
  // Step 2: they go from the text; the class (not the spaces) draws the indent.
  first.value = first.value.slice(leading);
  if (isCentred) return;
  const steps = Math.min(MOST_STEPS, Math.ceil(leading / SPACES_PER_STEP));
  line.properties.className = ['tmc-poem-line', `tmc-poem-indent-${steps}`];
}

/**
 * Counts a line with words and marks every fifth with its number (board B17).
 *
 * @param line - one line of a stanza
 * @param lineCount - the poem's lines so far, carried from stanza to stanza
 * @returns nothing; the line is changed in place
 */
export function numberLine(line: Element, lineCount: { value: number }): void {
  // An empty line is a pause, not a line of the poem.
  const hasWords = line.children.some(
    (child) => child.type !== 'text' || child.value.trim() !== '',
  );
  if (!hasWords) return;
  lineCount.value += 1;
  if (lineCount.value % NUMBER_EVERY === 0) {
    line.properties.dataLineNumber = String(lineCount.value);
  }
}

/**
 * The plugin itself.
 *
 * @param options - the stanza label
 * @returns the tree transformer
 */
export function poemStanzas(options: PoemStanzasOptions) {
  return (tree: Root) => {
    let stanzaNumber = 0;
    const lineCount = { value: 0 };
    for (const part of tree.children) {
      // A poem title inside the chapter starts another poem, so its lines count from 1 again.
      if (part.type === 'element' && part.tagName === 'h3') lineCount.value = 0;
      // Step 1: only top-level paragraphs of words are stanzas.
      if (part.type !== 'element' || part.tagName !== 'p') continue;
      if (part.children.some(isMedia)) continue;
      // Step 2: name the stanza for screen readers, then lay out its lines.
      stanzaNumber += 1;
      part.properties.role = 'group';
      part.properties.ariaLabel = options.stanzaLabel(stanzaNumber);
      const lines = splitPoemLines(part.children);
      lines.forEach((line) => applyLineIndent(line, options.isCentred === true));
      if (options.hasLineNumbers === true) lines.forEach((line) => numberLine(line, lineCount));
      part.children = lines;
    }
  };
}
