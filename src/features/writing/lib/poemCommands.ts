/**
 * poemCommands: what the poem editor's keys and buttons do to the line with the caret (LAYOUTS-4;
 * board D15-EditorPoem, "How it acts: Chapter editor, poem layout").
 *
 * A poem is stored as one paragraph per stanza, its lines joined by hard breaks (MUST-2). So:
 * - a line runs from the start of its stanza, or the hard break before it, to the next hard break
 *   or the stanza's end (currentPoemLine);
 * - an indent is four spaces at the start of the line, up to four steps (Tab and the Indent
 *   button; Shift+Tab and Outdent take one back). On save the spaces become non-breaking spaces
 *   (keepLineIndents in poemMode.ts), so a line loaded again starts with those: both count;
 * - a stanza break ends the stanza at the caret and starts the next (the Stanza break button; two
 *   Enters do the same, poemMode.ts);
 * - poemCounts() gives the "11 lines · 3 stanzas" of the paper's foot and the "This poem" panel.
 * Who uses it: poemMode.ts (Tab and Shift+Tab), EditorToolbar (the buttons), EditorPaper and
 * PoemPanel (the counts).
 */
import type { Editor } from '@tiptap/core';
import type { EditorState } from '@tiptap/pm/state';

import type { EditorNode } from './chapterMarkdown';

/** Spaces in one indent step (the board's "indent the line, up to 4 steps"). */
export const POEM_INDENT_SPACES = 4;

/** The most indent steps a line can have. */
export const POEM_MOST_INDENT_STEPS = 4;

/** Where one line of a stanza starts and ends in the document. */
export interface PoemLineRange {
  from: number;
  to: number;
}

/**
 * The line with the caret: from the hard break before it (or the stanza's start) to the next one
 * (or the stanza's end).
 *
 * @param state - the editor's state
 * @returns the line's range, or null when the caret isn't in a stanza (a title, a list, a quote)
 */
export function currentPoemLine(state: EditorState): PoemLineRange | null {
  // Step 1: only in a stanza, a paragraph at the top of the text.
  const { $from } = state.selection;
  if ($from.depth !== 1 || $from.parent.type.name !== 'paragraph') return null;
  const stanzaStart = $from.start();
  const caretOffset = $from.parentOffset;
  let from = stanzaStart;
  let to = $from.end();
  // Step 2: the last hard break before the caret starts the line, the first one after ends it.
  $from.parent.forEach((node, offset) => {
    if (node.type.name !== 'hardBreak') return;
    if (offset < caretOffset) from = stanzaStart + offset + 1;
    else to = Math.min(to, stanzaStart + offset);
  });
  return { from, to };
}

/**
 * How many indent characters (spaces or non-breaking spaces) a line starts with.
 *
 * @param state - the editor's state
 * @param line - the line's range
 * @returns the count
 */
function leadingSpaces(state: EditorState, line: PoemLineRange): number {
  const text = state.doc.textBetween(line.from, line.to, '', '');
  return /^[ \u00a0]*/.exec(text)?.[0].length ?? 0;
}

/**
 * Indents the line with the caret one step, or takes one step back.
 *
 * @param editor - the editor
 * @param direction - 1 to indent, -1 to outdent
 * @returns true when the caret was in a stanza (the key is then the poem's, even at the limit),
 *   false otherwise (the key does what it always does)
 */
export function indentPoemLine(editor: Editor, direction: 1 | -1): boolean {
  // Step 1: the line, and the spaces it starts with.
  const { state } = editor;
  const line = currentPoemLine(state);
  if (line === null) return false;
  const spaces = leadingSpaces(state, line);
  // Step 2: indent, up to four steps: four spaces at the start of the line.
  if (direction === 1) {
    if (spaces >= POEM_INDENT_SPACES * POEM_MOST_INDENT_STEPS) return true;
    editor.view.dispatch(state.tr.insertText(' '.repeat(POEM_INDENT_SPACES), line.from));
    return true;
  }
  // Step 3: outdent: up to four of those spaces go; a line without any stays as it is.
  const removed = Math.min(spaces, POEM_INDENT_SPACES);
  if (removed > 0) editor.view.dispatch(state.tr.delete(line.from, line.from + removed));
  return true;
}

/**
 * Ends the stanza at the caret and starts the next one there. A hard break right beside the
 * caret goes, so no empty line is left at the end of one stanza or the start of the next.
 *
 * @param editor - the editor
 * @returns true when the stanza was split, false when the caret isn't in a stanza
 */
export function breakPoemStanza(editor: Editor): boolean {
  // Step 1: only in a stanza.
  const { $from, empty } = editor.state.selection;
  if ($from.depth !== 1 || $from.parent.type.name !== 'paragraph') return false;
  const chain = editor.chain().focus();
  // Step 2: the line break beside the caret becomes the gap between the stanzas.
  if (empty && $from.nodeBefore?.type.name === 'hardBreak') {
    chain.deleteRange({ from: $from.pos - 1, to: $from.pos });
  } else if (empty && $from.nodeAfter?.type.name === 'hardBreak') {
    chain.deleteRange({ from: $from.pos, to: $from.pos + 1 });
  }
  // Step 3: split there.
  return chain.splitBlock().run();
}

/** A poem's lines and stanzas, as the foot and the "This poem" panel count them. */
export interface PoemCounts {
  lines: number;
  stanzas: number;
}

/**
 * Counts one stanza's lines that hold words (an empty line is a gap, not a line).
 *
 * @param stanza - a paragraph node
 * @returns the number of lines with words
 */
function linesInStanza(stanza: EditorNode): number {
  let lines = 0;
  let lineHasWords = false;
  for (const node of stanza.content ?? []) {
    if (node.type === 'hardBreak') {
      if (lineHasWords) lines += 1;
      lineHasWords = false;
    } else if (node.type === 'text' && (node.text ?? '').trim() !== '') {
      lineHasWords = true;
    }
  }
  return lineHasWords ? lines + 1 : lines;
}

/**
 * Counts a poem's lines and stanzas. Poem titles, pictures and lists aren't lines.
 *
 * @param document - the editor's document
 * @returns the lines and the stanzas that hold at least one line
 */
export function poemCounts(document: EditorNode): PoemCounts {
  let lines = 0;
  let stanzas = 0;
  for (const node of document.content ?? []) {
    if (node.type !== 'paragraph') continue;
    const stanzaLines = linesInStanza(node);
    lines += stanzaLines;
    if (stanzaLines > 0) stanzas += 1;
  }
  return { lines, stanzas };
}
