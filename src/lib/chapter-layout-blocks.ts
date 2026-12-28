/**
 * Reads the pieces of a play and a poem out of a chapter's stored text, for the Word and PDF
 * builders (bundle LAYOUTS-5: "Word and PDF exports keep the layouts").
 *
 * A play and a poem are stored as ordinary Markdown (LAYOUTS-2 and LAYOUTS-4):
 * - a play's speech is a paragraph that opens with the speaker's name in bold and a colon,
 *   `**MARA:** Eleven.` (or `**MARA**: Eleven.`); a stage direction is a paragraph whose words are
 *   all in italics; acts are headings 2 and scenes headings 3;
 * - a poem's stanza is a paragraph whose lines are joined by line breaks; a line's indent is the
 *   non-breaking spaces it starts with, four a step, up to four steps; a poem title is a heading 3.
 * The reader reads the same forms from its HTML (src/features/reading/lib/playScript.ts and
 * poemStanzas.ts); this file reads them from the Markdown tree, so both builders lay a chapter out
 * the way the reader draws it.
 * Who uses it: src/lib/word/layoutsToWord.ts and src/lib/pdf/layoutsToPdf.ts. What it calls:
 * nothing; it only reads mdast nodes.
 */
import type { Paragraph, PhrasingContent } from 'mdast';

/** Spaces in one indent step, as the editor writes them (poemCommands.ts). */
export const POEM_SPACES_PER_STEP = 4;

/** The most indent steps a poem line can have (poemCommands.ts). */
export const POEM_MOST_STEPS = 4;

/** The longest name a speech may have (the cast's limit, src/schemas/playCast.ts). */
const MAXIMUM_NAME_LENGTH = 40;

/** One line of a poem: its indent in steps (0 to 4) and its words. */
export interface PoemLine {
  indentSteps: number;
  content: PhrasingContent[];
}

/** A play's paragraph, read: a speech (a name and its line) or a stage direction. */
export type PlayBlock =
  | { kind: 'speech'; name: string; line: PhrasingContent[] }
  | { kind: 'direction'; words: PhrasingContent[] };

/** The words inside an inline node, joined. */
function textOf(node: PhrasingContent): string {
  if ('value' in node && typeof node.value === 'string') return node.value;
  if ('children' in node) return node.children.map(textOf).join('');
  return '';
}

/** True for a paragraph that holds a picture or a music or video card (left to the prose rules). */
export function holdsMedia(paragraph: Paragraph): boolean {
  return paragraph.children.some((child) => child.type === 'image');
}

/**
 * Splits a stanza into its lines at each line break and each plain new line (older or imported
 * text), as the reader does (poemStanzas.ts, splitPoemLines).
 *
 * @param children - the stanza paragraph's content
 * @returns the lines' contents, in order (an empty line stays, as an empty line)
 */
function splitLines(children: PhrasingContent[]): PhrasingContent[][] {
  const lines: PhrasingContent[][] = [];
  let current: PhrasingContent[] = [];
  for (const child of children) {
    // Step 1: a line break ends the line.
    if (child.type === 'break') {
      lines.push(current);
      current = [];
      continue;
    }
    // Step 2: anything but plain text (bold, italic, a link, a footnote) joins the line as it is.
    if (child.type !== 'text') {
      current.push(child);
      continue;
    }
    // Step 3: a plain new line inside the text starts a line too.
    child.value.split('\n').forEach((piece, index) => {
      if (index > 0) {
        lines.push(current);
        current = [];
      }
      if (piece !== '') current.push({ type: 'text', value: piece });
    });
  }
  lines.push(current);
  return lines;
}

/**
 * Takes a line's leading spaces off its first text and turns them into indent steps. Any indent
 * counts as at least one step, so two pasted spaces still show (as the reader does).
 *
 * @param content - one line's content
 * @returns the line with its indent and without the spaces
 */
function indentedLine(content: PhrasingContent[]): PoemLine {
  const [first, ...rest] = content;
  if (first?.type !== 'text') return { indentSteps: 0, content };
  const leading = /^[ \u00a0]+/.exec(first.value)?.[0].length ?? 0;
  if (leading === 0) return { indentSteps: 0, content };
  const steps = Math.min(POEM_MOST_STEPS, Math.ceil(leading / POEM_SPACES_PER_STEP));
  const value = first.value.slice(leading);
  return { indentSteps: steps, content: value === '' ? rest : [{ ...first, value }, ...rest] };
}

/**
 * A poem's stanza as lines with their indents.
 *
 * @param paragraph - a top-level paragraph of a poem chapter
 * @returns its lines, in order
 */
export function poemLinesOf(paragraph: Paragraph): PoemLine[] {
  return splitLines(paragraph.children).map(indentedLine);
}

/**
 * Takes a number of characters and the spaces after them off the start of a line's first text
 * (the colon after a name written as `**MARA**: …`).
 */
function dropLeading(line: PhrasingContent[], count: number): PhrasingContent[] {
  const [first, ...rest] = line;
  if (first?.type !== 'text') return line;
  const value = first.value.slice(count).replace(/^\s+/, '');
  return value === '' ? rest : [{ ...first, value }, ...rest];
}

/**
 * Reads a paragraph as a speech, in the two forms the editor and the reader read.
 *
 * @param paragraph - a top-level paragraph of a play chapter
 * @returns the name and the line, or null when it isn't a speech
 */
function speechOf(paragraph: Paragraph): PlayBlock | null {
  // Step 1: the paragraph must open with bold text.
  const [first, ...rest] = paragraph.children;
  if (first?.type !== 'strong') return null;
  const bold = textOf(first).trim();
  // Step 2: the colon sits inside the bold, or opens the text after it.
  let name: string;
  let line: PhrasingContent[];
  if (bold.endsWith(':')) {
    name = bold.slice(0, -1).trim();
    line = dropLeading(rest, 0);
  } else if (rest[0]?.type === 'text' && rest[0].value.startsWith(':')) {
    name = bold;
    line = dropLeading(rest, 1);
  } else {
    return null;
  }
  // Step 3: a name has words and fits the cast's limit.
  if (name === '' || name.length > MAXIMUM_NAME_LENGTH) return null;
  return { kind: 'speech', name, line };
}

/**
 * Reads a play's paragraph: a speech, a stage direction (every word in italics), or neither.
 *
 * @param paragraph - a top-level paragraph of a play chapter
 * @returns the speech or the direction, or null for anything else (left to the prose rules)
 */
export function playBlockOf(paragraph: Paragraph): PlayBlock | null {
  if (holdsMedia(paragraph)) return null;
  const speech = speechOf(paragraph);
  if (speech !== null) return speech;
  // Step 1: a direction is a paragraph whose every part with words in it is italic.
  const partsWithWords = paragraph.children.filter((child) => textOf(child).trim() !== '');
  const isAllItalic = partsWithWords.every((child) => child.type === 'emphasis');
  if (partsWithWords.length === 0 || !isAllItalic) return null;
  // Step 2: its words, with the parts between them: a line break, a space and a footnote's number
  // hold no words, but without them two lines run together (S1-E5-31).
  return {
    kind: 'direction',
    words: paragraph.children.flatMap((child) =>
      child.type === 'emphasis' ? child.children : [child],
    ),
  };
}
