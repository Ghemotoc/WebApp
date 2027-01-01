/**
 * Finds the paragraphs of a .txt file (story S1-E3-31).
 *
 * Programs write text files in two ways. Some put each paragraph on one long line. Others break
 * every line after about 70 letters and leave an empty line between paragraphs. Reading the second
 * kind as the first would turn every line into a paragraph, so the lines are measured first.
 * Who calls it: textSections.ts. What it calls: nothing.
 */
import type { EditorNode } from '@/features/writing/lib/chapterMarkdown';

/** A line longer than this is a whole paragraph on one line. */
const LONG_LINE = 120;

/** Lines cut by a program are about 70 letters long; a poem's or a list's lines are shorter. */
const FULL_LINE = 45;

/** A paragraph of lines, with a line break between them. */
function paragraphOf(lines: string[]): EditorNode {
  const content = lines.flatMap((line, index): EditorNode[] =>
    index === 0
      ? [{ type: 'text', text: line }]
      : [{ type: 'hardBreak' }, { type: 'text', text: line }],
  );
  return { type: 'paragraph', content };
}

/** The groups of lines between empty lines. */
function lineGroups(text: string): string[][] {
  return text
    .split(/\n[ \t]*(?:\n[ \t]*)+/)
    .map((group) =>
      group
        .split('\n')
        .map((line) => line.trim())
        .filter((line) => line !== ''),
    )
    .filter((lines) => lines.length > 0);
}

/** Whether most lines run to the edge, so a program cut them and not the writer. */
function isCutByProgram(lines: string[]): boolean {
  const beforeLast = lines.slice(0, -1);
  const fullLines = beforeLast.filter((line) => line.length >= FULL_LINE).length;
  return beforeLast.length > 0 && fullLines > beforeLast.length / 2;
}

/** The paragraphs of one group of lines. */
function paragraphsOf(lines: string[]): EditorNode[] {
  // A short first line above full ones is a heading without an empty line under it.
  const [first = '', ...rest] = lines;
  const hasHeading = first.length < FULL_LINE && rest.length > 1 && isCutByProgram(rest);
  if (hasHeading) return [paragraphOf([first]), paragraphOf([rest.join(' ')])];
  return [paragraphOf(isCutByProgram(lines) ? [lines.join(' ')] : lines)];
}

/**
 * The paragraphs of a plain text.
 *
 * @param text - the file's text, with "\n" line endings
 * @returns one block for each paragraph
 */
export function plainTextBlocks(text: string): EditorNode[] {
  const groups = lineGroups(text);
  // Step 1: each paragraph on its own line, with or without empty lines between them.
  const isOneLineEach = text.split('\n').some((line) => line.length > LONG_LINE);
  if (isOneLineEach) return groups.flat().map((line) => paragraphOf([line]));
  // Step 2: lines cut by a program become one again; a poem keeps its lines.
  return groups.flatMap(paragraphsOf);
}
