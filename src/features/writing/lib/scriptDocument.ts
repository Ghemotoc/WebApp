/**
 * The film script layout's document helpers (S1-E3-25). The editor holds a script as one kind of
 * block, `scriptLine`, which says which of the six kinds it is; the stored text is ordinary
 * Markdown (src/lib/chapter-script-blocks.ts says how each kind is written). This file turns one
 * into the other, reads pasted scripts and counts the footer's numbers.
 * Who calls it: useChapterEditor (showing and switching), chapterMarkdown.ts (saving),
 * scriptMode.ts (pasting) and useScriptCaret (counting). What it calls: chapter-script-blocks.ts.
 * Tests: scriptDocument.test.ts.
 */
import { isBracketLine, scriptKindOf, type ScriptKind } from '@/lib/chapter-script-blocks';

import type { EditorMark, EditorNode } from './chapterMarkdown';

/** The editor's node for one line of a script (scriptNodes.ts). */
export const SCRIPT_LINE_NODE = 'scriptLine';

/** The longest pasted name read as a character's. */
const MAXIMUM_PASTED_NAME = 40;

/** The words of inline nodes, footnotes and breaks left out. */
function wordsOf(nodes: EditorNode[] | undefined): string {
  return (nodes ?? []).map((node) => (node.type === 'text' ? (node.text ?? '') : '')).join('');
}

/** True when every run of text carries this mark, and there is text. */
function isAllMarked(nodes: EditorNode[], type: EditorMark['type']): boolean {
  const texts = nodes.filter((node) => node.type === 'text' && (node.text ?? '').trim() !== '');
  return (
    texts.length > 0 && texts.every((node) => (node.marks ?? []).some((mark) => mark.type === type))
  );
}

/** A copy of the content with one kind of mark taken off every text run. */
function withoutMark(nodes: EditorNode[], type: EditorMark['type']): EditorNode[] {
  return nodes.map((node) => {
    if (node.type !== 'text') return node;
    const marks = (node.marks ?? []).filter((mark) => mark.type !== type);
    const copy: EditorNode = { type: 'text', text: node.text ?? '' };
    return marks.length === 0 ? copy : { ...copy, marks };
  });
}

/** A script line holding these words. */
export function scriptLine(kind: ScriptKind, content: EditorNode[]): EditorNode {
  const line: EditorNode = { type: SCRIPT_LINE_NODE, attrs: { kind } };
  return content.length === 0 ? line : { ...line, content };
}

/**
 * One stored block as script lines.
 *
 * @param node - a top-level block of the editor's document
 * @returns the lines, or the node itself for a list, a picture or a card
 */
function toScriptLines(node: EditorNode): EditorNode[] {
  const content = node.content ?? [];
  // Step 1: a quote's paragraphs are a speech each, or how it is said.
  if (node.type === 'blockquote') {
    if (!content.every((child) => child.type === 'paragraph')) return [node];
    return content.map((child) => lineFrom(child.content ?? [], 0, true));
  }
  if (node.type === 'heading') {
    return [lineFrom(content, node.attrs?.level === 2 ? 2 : 3, false)];
  }
  if (node.type === 'paragraph') return [lineFrom(content, 0, false)];
  return [node];
}

/** A stored paragraph or heading as the line it is; a name loses its bold (the page draws it). */
function lineFrom(content: EditorNode[], headingLevel: number, isQuoted: boolean): EditorNode {
  const kind = scriptKindOf({
    headingLevel,
    isQuoted,
    isAllBold: isAllMarked(content, 'bold'),
    words: wordsOf(content),
  });
  return scriptLine(kind, kind === 'character' ? withoutMark(content, 'bold') : content);
}

/**
 * Turns a document read from stored Markdown into script lines.
 *
 * @param document - the editor's document (markdownToEditorDocument)
 * @returns a copy with script lines; lists, pictures and cards stay as they are
 */
export function toScriptDocument(document: EditorNode): EditorNode {
  return { ...document, content: (document.content ?? []).flatMap(toScriptLines) };
}

/**
 * One script line as the block Markdown stores: the reverse of lineFrom().
 *
 * @param node - a block of the editor's document
 * @returns the block to store for a script line, or the node itself
 */
export function scriptLineToBlock(node: EditorNode): EditorNode {
  if (node.type !== SCRIPT_LINE_NODE) return node;
  const kind = node.attrs?.kind as ScriptKind;
  const content = node.content ?? [];
  // An empty line stores nothing of its own: no empty heading or quote is left behind.
  if (content.length === 0) return { type: 'paragraph' };
  if (kind === 'scene') return { type: 'heading', attrs: { level: 3 }, content };
  if (kind === 'transition') return { type: 'heading', attrs: { level: 2 }, content };
  const paragraph: EditorNode = { type: 'paragraph', content: storedContent(kind, content) };
  if (kind === 'dialogue' || kind === 'bracket')
    return { type: 'blockquote', content: [paragraph] };
  return paragraph;
}

/** A line's words as stored: a name is all bold. */
function storedContent(kind: ScriptKind, content: EditorNode[]): EditorNode[] {
  if (kind !== 'character') return content;
  return content.map((node) => {
    if (node.type !== 'text') return node;
    const marks = (node.marks ?? []).filter((mark) => mark.type !== 'bold');
    return { ...node, marks: [...marks, { type: 'bold' as const }] };
  });
}

/**
 * The whole document back to ordinary blocks, for a script switched to another layout.
 *
 * @param document - the editor's document
 * @returns a copy without script lines; the stored Markdown is the same either way
 */
export function fromScriptDocument(document: EditorNode): EditorNode {
  return { ...document, content: (document.content ?? []).map(scriptLineToBlock) };
}

/* ---------- Pasting and typing ---------- */

/** A line that opens a scene: "INT." or "EXT." first. */
const sceneStart = /^\s*(int|ext)\./i;

/** A line that is a transition: it ends in "TO:". */
const transitionEnd = /\bTO:\s*$/;

/**
 * The kind a typed line turns into by itself: "INT." or "EXT." at the start makes a scene, "TO:"
 * at the end a transition.
 *
 * @param words - the line's words as they are after the key
 * @returns the new kind, or null to leave the line as it is
 */
export function autoKindOf(words: string): 'scene' | 'transition' | null {
  if (sceneStart.test(words)) return 'scene';
  return transitionEnd.test(words) ? 'transition' : null;
}

/** True for a pasted line that is a name: short, all capitals, no sentence ending. */
function looksLikePastedName(words: string): boolean {
  const trimmed = words.trim();
  if (trimmed === '' || trimmed.length > MAXIMUM_PASTED_NAME) return false;
  if (!/\p{Lu}/u.test(trimmed) || trimmed !== trimmed.toUpperCase()) return false;
  return !/[.!?,;:]$/.test(trimmed.replace(/\([^)]*\)$/, '').trim());
}

/**
 * The kind of one pasted line, given the kind of the line before it.
 *
 * @param words - the pasted line
 * @param before - the kind of the line above, or null at the start
 * @returns its kind
 */
export function pastedKindOf(words: string, before: ScriptKind | null): ScriptKind {
  const auto = autoKindOf(words);
  if (auto !== null) return auto;
  const followsName = before === 'character' || before === 'bracket';
  if (followsName) return isBracketLine(words) ? 'bracket' : 'dialogue';
  return looksLikePastedName(words) ? 'character' : 'action';
}

/* ---------- Counts ---------- */

/** The footer's counts: scenes and spoken lines ("2 scenes · 4 lines"). */
export interface ScriptCounts {
  scenes: number;
  lines: number;
}

/**
 * Counts a script's scenes and speeches.
 *
 * @param document - the editor's document
 * @returns the number of scene lines and dialogue lines
 */
export function countScriptLines(document: EditorNode): ScriptCounts {
  const counts: ScriptCounts = { scenes: 0, lines: 0 };
  for (const node of document.content ?? []) {
    if (node.type !== SCRIPT_LINE_NODE) continue;
    if (node.attrs?.kind === 'scene') counts.scenes += 1;
    if (node.attrs?.kind === 'dialogue') counts.lines += 1;
  }
  return counts;
}
