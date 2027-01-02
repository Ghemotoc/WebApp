/**
 * Song lyrics in the poem layout (S1-E3-27; board D34): a stanza can have a name above it, such as
 * "Verse 1" or "Chorus".
 *
 * In the editor the name is a block of its own (songPart) right above its stanza. In the stored
 * text it is the stanza's first line, in bold brackets: `**[Chorus]**` (chapter-bracket-names.ts
 * says why). This file holds the block, the two changes between block and line, what the Verse,
 * Chorus and Bridge buttons do, and how pasted lyrics get their names.
 * Who uses it: editorExtensions.ts (the block), useChapterEditor (load and save), songMode.ts
 * (keys and paste), EditorToolbar (the buttons) and useSongCaret (which button is pressed).
 * Errors: none; a name that can't be kept as one stays in the text as ordinary words.
 */
import { Node, type Editor } from '@tiptap/core';
import type { EditorState } from '@tiptap/pm/state';

import { bracketNameOf, LONGEST_BRACKET_NAME } from '@/lib/chapter-bracket-names';
import { songPartKindOf, type LayoutWords, type SongPartKind } from '@/lib/layout-words';

import type { EditorNode } from './chapterMarkdown';

/** The block's name in the editor's document. */
export const SONG_PART_NODE = 'songPart';

/** The name above a stanza: plain text, never bold or a link. */
export const SongPartNode = Node.create({
  name: SONG_PART_NODE,
  group: 'block',
  content: 'text*',
  marks: '',
  defining: true,
  parseHTML() {
    return [{ tag: 'div[data-song-part]' }];
  },
  renderHTML() {
    return ['div', { class: 'tmc-song-part', 'data-song-part': '' }, 0];
  },
});

/* ---------- Between the block and the stored line ---------- */

/** The words of a run of inline nodes. */
function textOf(nodes: EditorNode[] = []): string {
  return nodes.map((node) => node.text ?? '').join('');
}

/** A name block. */
function partBlock(name: string): EditorNode {
  return { type: SONG_PART_NODE, content: [{ type: 'text', text: name }] };
}

/** A stanza's content cut into lines at its hard breaks. */
function linesOf(content: EditorNode[]): EditorNode[][] {
  const lines: EditorNode[][] = [[]];
  for (const node of content) {
    if (node.type === 'hardBreak') lines.push([]);
    else lines.at(-1)?.push(node);
  }
  return lines;
}

/** Lines joined into a stanza again. */
function stanzaOf(lines: EditorNode[][]): EditorNode {
  const content = lines.flatMap((line, index) =>
    index === 0 ? line : [{ type: 'hardBreak' }, ...line],
  );
  return content.length === 0 ? { type: 'paragraph' } : { type: 'paragraph', content };
}

/** The name on a stored line: only words in brackets, every one of them bold. */
function storedNameOf(line: EditorNode[]): string | null {
  const isBold = line.every((node) => node.marks?.some((mark) => mark.type === 'bold') === true);
  return line.length > 0 && isBold ? bracketNameOf(textOf(line)) : null;
}

/**
 * The stored text's named stanzas as the editor shows them: the name in a block above the stanza.
 *
 * @param document - a document made from stored Markdown
 * @returns the document with a songPart block for each name; a poem without names is unchanged
 */
export function toSongDocument(document: EditorNode): EditorNode {
  const content = (document.content ?? []).flatMap((node) => {
    if (node.type !== 'paragraph') return [node];
    const [first = [], ...rest] = linesOf(node.content ?? []);
    const name = storedNameOf(first);
    if (name === null) return [node];
    return rest.length === 0 ? [partBlock(name)] : [partBlock(name), stanzaOf(rest)];
  });
  // The caret needs a line to stand on after a name that ends the poem.
  if (content.at(-1)?.type === SONG_PART_NODE) content.push({ type: 'paragraph' });
  return { ...document, content };
}

/** A name as it can be stored: one line, no brackets inside, not longer than a name may be. */
function storableName(name: string): string {
  const oneLine = name.replace(/[[\]]/g, '').replace(/\s+/g, ' ').trim();
  return Array.from(oneLine).slice(0, LONGEST_BRACKET_NAME).join('').trim();
}

/** The stanza with its name as the first line, in bold brackets. */
function namedStanza(name: string, stanza: EditorNode | null): EditorNode {
  const nameLine: EditorNode = { type: 'text', text: `[${name}]`, marks: [{ type: 'bold' }] };
  const lines = stanza?.content ?? [];
  const content = lines.length === 0 ? [nameLine] : [nameLine, { type: 'hardBreak' }, ...lines];
  return { type: 'paragraph', content };
}

/**
 * The editor's document with each name back in its stanza, as it is stored.
 *
 * @param document - the editor's document
 * @returns the document without songPart blocks; an empty name is dropped, its stanza stays
 */
export function fromSongDocument(document: EditorNode): EditorNode {
  const content: EditorNode[] = [];
  let waitingName = '';
  for (const node of document.content ?? []) {
    if (node.type === SONG_PART_NODE) {
      // Step 1: a name with another name right after it stands alone.
      if (waitingName !== '') content.push(namedStanza(waitingName, null));
      waitingName = storableName(textOf(node.content));
      continue;
    }
    // Step 2: the stanza right below takes the name; above anything else the name stands alone.
    const isStanza = node.type === 'paragraph';
    if (waitingName !== '') content.push(namedStanza(waitingName, isStanza ? node : null));
    if (waitingName === '' || !isStanza) content.push(node);
    waitingName = '';
  }
  if (waitingName !== '') content.push(namedStanza(waitingName, null));
  return { ...document, content };
}

/* ---------- Pasted and typed lyrics ---------- */

/**
 * The name that a typed or pasted line gives, "[Chorus]" being the usual way to write lyrics.
 *
 * @param line - the whole line
 * @param isSong - true in a song: any name counts. In another poem only the words that the
 *   buttons write count, so a line like "[silence]" stays a line of the poem
 * @returns the name, or null for a line of the poem
 */
export function typedNameOf(line: string, isSong: boolean): string | null {
  const name = bracketNameOf(line);
  return name !== null && (isSong || songPartKindOf(name) !== null) ? name : null;
}

/** One pasted stanza, cut where a line is a name; the same stanza when none is. */
function withTypedNames(stanza: EditorNode, isSong: boolean): EditorNode[] {
  const allLines = linesOf(stanza.content ?? []);
  if (allLines.every((line) => typedNameOf(textOf(line), isSong) === null)) return [stanza];
  const blocks: EditorNode[] = [];
  let lines: EditorNode[][] = [];
  /** Ends the stanza that is being read. */
  const endStanza = () => {
    if (lines.length > 0) blocks.push(stanzaOf(lines));
    lines = [];
  };
  for (const line of allLines) {
    const name = typedNameOf(textOf(line), isSong);
    if (name === null) {
      lines.push(line);
      continue;
    }
    endStanza();
    blocks.push(partBlock(name));
  }
  endStanza();
  return blocks;
}

/**
 * Pasted stanzas with their names as blocks.
 *
 * @param blocks - the pasted blocks, top level only
 * @param isSong - see typedNameOf()
 * @returns the blocks; the same ones when no line is a name
 */
export function pastedSongBlocks(blocks: EditorNode[], isSong: boolean): EditorNode[] {
  return blocks.flatMap((node) =>
    node.type === 'paragraph' ? withTypedNames(node, isSong) : [node],
  );
}

/* ---------- The name over the stanza with the caret ---------- */

/** A name block in the document. */
export interface SongPartPlace {
  name: string;
  /** Where the block starts and ends. */
  from: number;
  to: number;
}

/**
 * The name over the stanza with the caret, or the name that the caret is in.
 *
 * @param state - the editor's state
 * @returns the name and its place, or null when the stanza has none
 */
export function currentSongPart(state: EditorState): SongPartPlace | null {
  const { $from } = state.selection;
  if ($from.depth !== 1) return null;
  const blockStart = $from.before(1);
  if ($from.parent.type.name === SONG_PART_NODE) {
    return { name: $from.parent.textContent, from: blockStart, to: $from.after(1) };
  }
  const above = state.doc.resolve(blockStart).nodeBefore;
  if ($from.parent.type.name !== 'paragraph' || above?.type.name !== SONG_PART_NODE) return null;
  return { name: above.textContent, from: blockStart - above.nodeSize, to: blockStart };
}

/** True when a stanza of this poem has a name, so the poem is a song. */
export function documentHasSongPart(state: EditorState): boolean {
  let hasPart = false;
  state.doc.forEach((node) => {
    if (node.type.name === SONG_PART_NODE) hasPart = true;
  });
  return hasPart;
}

/** The number for a new verse: one more than the highest one above the caret's stanza. */
function nextVerseNumber(state: EditorState, before: number): number {
  let highest = 0;
  state.doc.forEach((node, offset) => {
    if (node.type.name !== SONG_PART_NODE || offset >= before) return;
    if (songPartKindOf(node.textContent) !== 'verse') return;
    highest = Math.max(highest, Number(/\d+\s*$/.exec(node.textContent)?.[0] ?? 1));
  });
  return highest + 1;
}

/** What a button writes: "Verse 2" for a verse, which counts itself, or the bare word. */
function nameFor(
  state: EditorState,
  kind: SongPartKind,
  words: LayoutWords,
  before: number,
): string {
  return kind === 'verse' ? `${words.verse} ${nextVerseNumber(state, before)}` : words[kind];
}

/**
 * The Verse, Chorus and Bridge buttons: name the stanza with the caret, change its name, or take
 * the name away when it has this one already.
 *
 * @param editor - the editor
 * @param kind - the button's part
 * @param words - the words in the story's language
 * @returns true when the stanza changed, false when the caret isn't in a stanza
 */
export function toggleSongPart(editor: Editor, kind: SongPartKind, words: LayoutWords): boolean {
  const { state } = editor;
  const { $from } = state.selection;
  const part = currentSongPart(state);
  const { tr, schema } = state;
  if (part === null) {
    // Step 1: no name yet: a new block above the stanza, the caret stays in its line.
    if ($from.depth !== 1 || $from.parent.type.name !== 'paragraph') return false;
    const place = $from.before(1);
    const block = schema.nodeFromJSON(partBlock(nameFor(state, kind, words, place)));
    tr.insert(place, block);
  } else if (songPartKindOf(part.name) === kind) {
    // Step 2: the same button again: the name goes, the stanza stays.
    tr.delete(part.from, part.to);
  } else {
    // Step 3: another name takes its place.
    tr.insertText(nameFor(state, kind, words, part.from), part.from + 1, part.to - 1);
  }
  editor.view.dispatch(tr.scrollIntoView());
  editor.commands.focus();
  return true;
}
