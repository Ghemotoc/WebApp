/**
 * The keys and the paste rule for song lyrics (S1-E3-27; board D34).
 *
 * In a poem:
 * - Enter in a name goes to the stanza under it;
 * - a line that is only "[Chorus]" becomes the name of the stanza after it when Enter is pressed,
 *   and so do such lines in pasted lyrics;
 * - Backspace in an empty name takes it away, and at the start of a named stanza it goes to the
 *   name's end, so the two never run together.
 * It does nothing while the chapter isn't a poem (storage.poemMode.isPoem).
 * Who uses it: editorExtensions.ts. useChapterEditor sets storage.songMode.isSongStory from the
 * story's genres. What it calls: songParts.ts and poemCommands.ts.
 */
import { Extension, type Editor } from '@tiptap/core';
import { Fragment, Slice } from '@tiptap/pm/model';
import { Plugin, PluginKey, TextSelection, type EditorState } from '@tiptap/pm/state';

import type { EditorNode } from './chapterMarkdown';
import { currentPoemLine } from './poemCommands';
import { documentHasSongPart, pastedSongBlocks, SONG_PART_NODE, typedNameOf } from './songParts';

/** What the extension remembers. */
export interface SongModeStorage {
  /** True when the story's genre is Song lyrics. */
  isSongStory: boolean;
}

declare module '@tiptap/core' {
  interface Storage {
    songMode: SongModeStorage;
  }
}

/** True when the poem is a song: by the story's genre, or because a stanza has a name already. */
export function isSongChapter(editor: Editor): boolean {
  return editor.storage.songMode.isSongStory || documentHasSongPart(editor.state);
}

/** True when the caret stands alone in a name block. */
function isInName(state: EditorState): boolean {
  const { $from, empty } = state.selection;
  return empty && $from.parent.type.name === SONG_PART_NODE;
}

/** Enter in a name: the caret goes to the start of the stanza under it, made if there is none. */
function goToStanza(editor: Editor): boolean {
  const { state } = editor;
  const below = state.selection.$from.after(1);
  const { tr, schema } = state;
  const isStanzaBelow = state.doc.resolve(below).nodeAfter?.type.name === 'paragraph';
  if (!isStanzaBelow) tr.insert(below, schema.nodeFromJSON({ type: 'paragraph' }));
  tr.setSelection(TextSelection.create(tr.doc, below + 1));
  editor.view.dispatch(tr.scrollIntoView());
  return true;
}

/** Enter at the end of a "[Chorus]" line: the line becomes the name of a new stanza. */
function nameFromLine(editor: Editor): boolean {
  const { state } = editor;
  const line = currentPoemLine(state);
  const { $from, empty } = state.selection;
  if (line === null || !empty || $from.pos !== line.to) return false;
  const name = typedNameOf(
    state.doc.textBetween(line.from, line.to, '', ''),
    isSongChapter(editor),
  );
  if (name === null) return false;
  // Step 1: the lines before it stay a stanza, the lines after it are the named one.
  const before = state.doc.slice($from.start(), line.from).content;
  const after = state.doc.slice(line.to, $from.end()).content;
  const stanzas = [
    { content: withoutBreakAt(before, 'end'), isNamed: false },
    { content: withoutBreakAt(after, 'start'), isNamed: true },
  ];
  const { schema } = state;
  const part = schema.nodeFromJSON({
    type: SONG_PART_NODE,
    content: [{ type: 'text', text: name }],
  });
  const paragraph = (content: Fragment) => schema.nodes.paragraph?.create(null, content) ?? part;
  const blocks = stanzas.flatMap(({ content, isNamed }) => {
    if (isNamed) return [part, paragraph(content)];
    return content.size === 0 ? [] : [paragraph(content)];
  });
  // Step 2: put them in the old stanza's place, the caret at the start of the named one.
  const place = $from.before(1);
  const tr = state.tr.replaceWith(place, $from.after(1), blocks);
  const sizeBeforeStanza = blocks.slice(0, -1).reduce((size, block) => size + block.nodeSize, 0);
  tr.setSelection(TextSelection.create(tr.doc, place + sizeBeforeStanza + 1));
  editor.view.dispatch(tr.scrollIntoView());
  return true;
}

/** Inline content without the hard break at one of its ends. */
function withoutBreakAt(content: Fragment, end: 'start' | 'end'): Fragment {
  const node = end === 'start' ? content.firstChild : content.lastChild;
  if (node?.type.name !== 'hardBreak') return content;
  return end === 'start' ? content.cut(1) : content.cut(0, content.size - 1);
}

/** Backspace: takes an empty name away, or goes from a stanza's start to the end of its name. */
function backspaceAtName(editor: Editor): boolean {
  const { state } = editor;
  const { $from, empty } = state.selection;
  if (!empty || $from.depth !== 1 || $from.parentOffset !== 0) return false;
  const blockStart = $from.before(1);
  if (isInName(state)) {
    if ($from.parent.content.size > 0) return false;
    editor.view.dispatch(state.tr.delete(blockStart, $from.after(1)));
    return true;
  }
  const above = state.doc.resolve(blockStart).nodeBefore;
  if (above?.type.name !== SONG_PART_NODE) return false;
  editor.view.dispatch(state.tr.setSelection(TextSelection.create(state.doc, blockStart - 1)));
  return true;
}

/** Pasted content with its "[Chorus]" lines as names; the same slice when there are none. */
function sliceWithNames(slice: Slice, editor: Editor): Slice {
  const blocks: EditorNode[] = [];
  slice.content.forEach((node) => blocks.push(node.toJSON() as EditorNode));
  const named = pastedSongBlocks(blocks, isSongChapter(editor));
  if (named.every((node, index) => node === blocks[index])) return slice;
  const nodes = named.map((node) => editor.schema.nodeFromJSON(node));
  // An end that is a name now is whole: nothing on the page runs into it.
  const isOpen = (node: EditorNode | undefined) => node?.type === 'paragraph';
  return new Slice(
    Fragment.fromArray(nodes),
    isOpen(named[0]) ? slice.openStart : 0,
    isOpen(named.at(-1)) ? slice.openEnd : 0,
  );
}

/** The keys and the paste rule, idle while the chapter isn't a poem. */
export const SongMode = Extension.create<Record<string, never>, SongModeStorage>({
  name: 'songMode',
  // Before poem mode (1000), whose Enter would only add a line.
  priority: 1100,
  addStorage() {
    return { isSongStory: false };
  },
  addKeyboardShortcuts() {
    const isPoem = (editor: Editor) => editor.storage.poemMode.isPoem;
    return {
      Enter: ({ editor }) => {
        if (!isPoem(editor)) return false;
        return isInName(editor.state) ? goToStanza(editor) : nameFromLine(editor);
      },
      Backspace: ({ editor }) => isPoem(editor) && backspaceAtName(editor),
    };
  },
  addProseMirrorPlugins() {
    const editor = this.editor;
    return [
      new Plugin({
        key: new PluginKey('songPaste'),
        props: {
          transformPasted: (slice) =>
            editor.storage.poemMode.isPoem ? sliceWithNames(slice, editor) : slice,
        },
      }),
    ];
  },
});
