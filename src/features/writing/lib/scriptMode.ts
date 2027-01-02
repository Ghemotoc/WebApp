/**
 * Script mode in the chapter editor (S1-E3-25; the film script rules of Robert's brief, 2 Jan 2027):
 * - Enter: after a character comes dialogue, after dialogue the next character, after a scene
 *   action, after action action, after a transition a scene; Enter in an empty name gives action.
 *   Enter in the middle of a line only splits it.
 * - Tab goes round Character, Action, Scene, Transition; Shift+Tab goes back. Escape, then Tab,
 *   leaves the text as everywhere else (WCAG 2.1.2, no keyboard trap).
 * - "INT." or "EXT." at the start of a line makes a scene, "TO:" at the end a transition, and "("
 *   in an empty dialogue makes the line saying how it is said.
 * - Pasted lines are read as a script (pastedKindOf()).
 * It marks the line with the caret (`tmc-script-current`, so the tag in the margin has room).
 * It does nothing while storage.isScript is false, so other layouts are unchanged.
 * Who uses it: editorExtensions.ts; useChapterEditor sets isScript; EditorToolbar calls
 * setScriptKind(); useScriptCaret reads the line with the caret.
 */
import { Extension, type Editor } from '@tiptap/core';
import { Fragment, Slice, type Node as ProseMirrorNode } from '@tiptap/pm/model';
import { Plugin, PluginKey, TextSelection, type EditorState } from '@tiptap/pm/state';
import { Decoration, DecorationSet } from '@tiptap/pm/view';

import type { ScriptKind } from '@/lib/chapter-script-blocks';

import { autoKindOf, pastedKindOf, SCRIPT_LINE_NODE } from './scriptDocument';

/** What the extension remembers while a chapter is open. */
export interface ScriptModeStorage {
  /** True when the chapter's layout is Script. */
  isScript: boolean;
  /** True after Escape: the next Tab leaves the text instead of changing the line. */
  tabLeaves: boolean;
}

declare module '@tiptap/core' {
  interface Storage {
    scriptMode: ScriptModeStorage;
  }
}

/** The line with the caret. */
export interface CurrentScriptLine {
  kind: ScriptKind;
  /** Where the line starts in the document. */
  blockPosition: number;
  node: ProseMirrorNode;
}

/** The order Tab moves through. */
const TAB_ORDER: ScriptKind[] = ['character', 'action', 'scene', 'transition'];

/** What Enter starts after each kind of line. */
const NEXT_KIND: Record<ScriptKind, ScriptKind> = {
  character: 'dialogue',
  bracket: 'dialogue',
  dialogue: 'character',
  scene: 'action',
  action: 'action',
  transition: 'scene',
};

/**
 * Finds the script line the caret is in.
 *
 * @param state - the editor's state
 * @returns the line, or null in a list, a picture or an ordinary paragraph
 */
export function currentScriptLine(state: EditorState): CurrentScriptLine | null {
  const { $from } = state.selection;
  if ($from.depth < 1) return null;
  const node = $from.node(1);
  if (node.type.name !== SCRIPT_LINE_NODE) return null;
  return { kind: node.attrs.kind as ScriptKind, blockPosition: $from.before(1), node };
}

/**
 * Changes the line the caret is in to another kind, its words kept (the toolbar, Tab, typing).
 *
 * @param editor - the chapter editor
 * @param kind - the kind to make it
 * @returns true when the caret was in a line or a paragraph
 */
export function setScriptKind(editor: Editor, kind: ScriptKind): boolean {
  const { $from } = editor.state.selection;
  const node = $from.depth < 1 ? null : $from.node(1);
  const type = editor.state.schema.nodes[SCRIPT_LINE_NODE];
  const canChange = node?.type.name === SCRIPT_LINE_NODE || node?.type.name === 'paragraph';
  if (node === null || type === undefined || !canChange) return false;
  const transaction = editor.state.tr.setNodeMarkup($from.before(1), type, { kind });
  editor.view.dispatch(transaction.scrollIntoView());
  editor.view.focus();
  return true;
}

/** The kind Tab (or Shift+Tab) turns a line into: dialogue counts as its character. */
export function nextScriptKindForTab(kind: ScriptKind, step: 1 | -1): ScriptKind {
  const from = kind === 'dialogue' || kind === 'bracket' ? 'character' : kind;
  const index = TAB_ORDER.indexOf(from);
  return TAB_ORDER[(index + step + TAB_ORDER.length) % TAB_ORDER.length] ?? 'character';
}

/** Puts a new, empty line of a kind after this one, with the caret in it. */
function startLine(editor: Editor, block: CurrentScriptLine, kind: ScriptKind): boolean {
  const { state } = editor;
  const type = state.schema.nodes[SCRIPT_LINE_NODE];
  if (type === undefined) return false;
  const end = block.blockPosition + block.node.nodeSize;
  const transaction = state.tr.insert(end, type.create({ kind }));
  transaction.setSelection(TextSelection.create(transaction.doc, end + 1));
  editor.view.dispatch(transaction.scrollIntoView());
  return true;
}

/** What Enter does in a script; false hands it to the editor's own Enter (a split). */
function handleEnter(editor: Editor): boolean {
  const block = currentScriptLine(editor.state);
  const { $from, empty } = editor.state.selection;
  if (block === null || !empty) return false;
  // Step 1: an empty name gives way to action.
  if (block.kind === 'character' && block.node.content.size === 0)
    return setScriptKind(editor, 'action');
  // Step 2: at the end of a line the next kind starts; in the middle the line only splits.
  if ($from.parentOffset < $from.parent.content.size) return false;
  return startLine(editor, block, NEXT_KIND[block.kind]);
}

/** Tab and Shift+Tab: the next or previous kind, unless Escape asked to leave the text. */
function handleTab(editor: Editor, step: 1 | -1): boolean {
  const storage = editor.storage.scriptMode;
  if (storage.tabLeaves) {
    storage.tabLeaves = false;
    return false;
  }
  const block = currentScriptLine(editor.state);
  if (block === null) return false;
  return setScriptKind(editor, nextScriptKindForTab(block.kind, step));
}

/**
 * Typing in a script: "(" in an empty dialogue makes the bracket line, and the words "INT.",
 * "EXT." and "TO:" turn action or a name into a scene or a transition.
 *
 * @returns true when script mode handled the typing
 */
function handleTextInput(editor: Editor, text: string): boolean {
  const block = currentScriptLine(editor.state);
  if (block === null) return false;
  if (block.kind === 'dialogue' && text === '(' && block.node.content.size === 0) {
    setScriptKind(editor, 'bracket');
    editor.commands.insertContent('(');
    return true;
  }
  if (block.kind !== 'action' && block.kind !== 'character') return false;
  const { $from } = editor.state.selection;
  const typed = block.node.textBetween(0, $from.parentOffset) + text;
  const kind = autoKindOf(typed);
  if (kind === null) return false;
  // The letter goes in first, then the line changes kind, so Undo takes the change back alone.
  editor.commands.insertContent(text);
  return setScriptKind(editor, kind);
}

/** Pasted paragraphs in a script become lines, read one after the other. */
function scriptPaste(slice: Slice, state: EditorState): Slice {
  const type = state.schema.nodes[SCRIPT_LINE_NODE];
  const nodes: ProseMirrorNode[] = [];
  let before: ScriptKind | null = currentScriptLine(state)?.kind ?? null;
  let hasChanged = false;
  slice.content.forEach((node) => {
    if (type === undefined || node.type.name !== 'paragraph' || node.textContent === '') {
      nodes.push(node);
      return;
    }
    before = pastedKindOf(node.textContent, before);
    nodes.push(type.create({ kind: before }, node.content));
    hasChanged = true;
  });
  return hasChanged ? new Slice(Fragment.fromArray(nodes), 0, 0) : slice;
}

/** The line with the caret, so its first line leaves room for the tag in the margin. */
function scriptDecorations(state: EditorState, storage: ScriptModeStorage): DecorationSet {
  const block = storage.isScript ? currentScriptLine(state) : null;
  if (block === null) return DecorationSet.empty;
  const to = block.blockPosition + block.node.nodeSize;
  return DecorationSet.create(state.doc, [
    Decoration.node(block.blockPosition, to, { class: 'tmc-script-current' }),
  ]);
}

/** The script mode extension. */
export const ScriptMode = Extension.create<Record<string, never>, ScriptModeStorage>({
  name: 'scriptMode',
  // Ahead of the paragraph's own Enter and the lists' Tab, as play mode is.
  priority: 1000,
  addStorage() {
    return { isScript: false, tabLeaves: false };
  },
  addKeyboardShortcuts() {
    /** A key handled only in a script. */
    const inScript = (handler: (editor: Editor) => boolean) => () =>
      this.storage.isScript && handler(this.editor);
    return {
      Enter: inScript(handleEnter),
      Tab: inScript((editor) => handleTab(editor, 1)),
      'Shift-Tab': inScript((editor) => handleTab(editor, -1)),
      Escape: inScript((editor) => {
        editor.storage.scriptMode.tabLeaves = true;
        return false;
      }),
    };
  },
  addProseMirrorPlugins() {
    const storage = this.storage;
    const editor = this.editor;
    return [
      new Plugin({
        key: new PluginKey('scriptMode'),
        props: {
          handleTextInput: (_view, _from, _to, text) => {
            storage.tabLeaves = false;
            return storage.isScript && handleTextInput(editor, text);
          },
          transformPasted: (slice, view) =>
            storage.isScript ? scriptPaste(slice, view.state) : slice,
          decorations: (state) => scriptDecorations(state, storage),
        },
      }),
    ];
  },
});
