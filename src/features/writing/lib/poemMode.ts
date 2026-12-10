/**
 * Poem mode in the chapter editor (bundle MUST-2; IDEA-20261106-1; story S1-E3-02).
 *
 * A poet's shape is the poem: every line break, the blank line between stanzas and the spaces a
 * line starts with. In poem mode:
 * - Enter starts a new line in the same stanza (a hard break); Enter on a line that is still
 *   empty turns it into the gap before a new stanza (a new paragraph). Shift+Enter is a new line
 *   as always. Lists, quotes and headings keep their usual Enter.
 * - Pasted plain text keeps its lines: one line break is a new line, a blank line a new stanza,
 *   and a tab or an em space at a line's start becomes one indent step (leadingIndent.ts).
 * - On save, the spaces a line starts with become non-breaking spaces, because Markdown drops
 *   ordinary ones there (keepLineIndents). They read the same everywhere the text is shown.
 * - Tab indents the line one step, up to four, and Shift+Tab takes a step back (LAYOUTS-4, board
 *   D15; poemCommands.ts). Escape, then Tab, leaves the text as everywhere else (WCAG 2.1.2, no
 *   keyboard trap).
 * - Every fifth line with words shows its number in the margin, as board D15 draws "5" and "10"
 *   beside the text (NEWLOOK-7b; poemLineNumbers). The editor always shows them; readers see them
 *   only when the "This poem" box's Line numbers switch is on. They are decorations, never text,
 *   so they are not saved and a screen reader doesn't read them.
 * The switch itself is stored per chapter (chapters.is_poem); the editor learns it through the
 * extension's storage (editor.storage.poemMode.isPoem).
 * Who uses it: editorExtensions.ts (the extension), useChapterEditor (keepLineIndents on save),
 * usePoemMode (sets the switch).
 */
import { Extension, type Editor } from '@tiptap/core';
import { Fragment, Slice, type Node as ProseMirrorNode } from '@tiptap/pm/model';
import { Plugin, PluginKey } from '@tiptap/pm/state';
import { Decoration, DecorationSet } from '@tiptap/pm/view';

import type { EditorNode } from './chapterMarkdown';
import { indentPoemLine } from './poemCommands';
import { leadingBlanksAsIndent } from './leadingIndent';

/** What the extension remembers: whether the chapter being edited is a poem. */
export interface PoemModeStorage {
  isPoem: boolean;
  /** True after Escape: the next Tab leaves the text instead of indenting (LAYOUTS-4). */
  tabLeaves: boolean;
}

declare module '@tiptap/core' {
  interface Storage {
    poemMode: PoemModeStorage;
  }
}

/** A non-breaking space: Markdown keeps it at the start of a line, where it drops a space. */
const NON_BREAKING_SPACE = ' ';

/** Four spaces for a pasted tab, the usual width of one indent in a poem. */
const TAB_AS_SPACES = '    ';

/**
 * One line of a pasted poem as editor nodes: its text, or nothing for an empty line.
 *
 * @param line - one line, without its line break
 * @returns a text node, or no node
 */
function lineNodes(line: string): EditorNode[] {
  // The line's own indent (tabs, em spaces) becomes indent steps; a tab later in it, four spaces.
  const text = leadingBlanksAsIndent(line).replace(/\t/g, TAB_AS_SPACES).replace(/\s+$/, '');
  return text === '' ? [] : [{ type: 'text', text }];
}

/**
 * Turns pasted plain text into stanzas: a blank line between stanzas, one line break per line.
 *
 * @param text - the pasted text, with \n, \r\n or \r line breaks
 * @returns one paragraph per stanza, its lines joined by hard breaks; none for empty text
 */
export function poemTextToParagraphs(text: string): EditorNode[] {
  // Step 1: one kind of line break, then the stanzas, split on lines that are empty or spaces.
  const stanzas = text.replace(/\r\n?/g, '\n').split(/\n[ \t]*\n+/);
  const paragraphs: EditorNode[] = [];
  for (const stanza of stanzas) {
    // Step 2: each stanza's lines without the empty ones at its start and end (a pasted text
    // often ends with a line break), with a hard break between two lines.
    const content: EditorNode[] = [];
    const lines = stanza.split('\n');
    while (lines.length > 0 && (lines[0] ?? '').trim() === '') lines.shift();
    while (lines.length > 0 && (lines.at(-1) ?? '').trim() === '') lines.pop();
    lines.forEach((line, index) => {
      if (index > 0) content.push({ type: 'hardBreak' });
      content.push(...lineNodes(line));
    });
    const hasWords = content.some((node) => node.type === 'text');
    if (hasWords) paragraphs.push({ type: 'paragraph', content });
  }
  return paragraphs;
}

/**
 * The spaces at the start of a text run turned into non-breaking spaces.
 *
 * @param text - a run of text that starts a line
 * @returns the same text, its leading spaces kept as non-breaking spaces
 */
function keepLeadingSpaces(text: string): string {
  const leading = /^ +/.exec(text)?.[0] ?? '';
  return NON_BREAKING_SPACE.repeat(leading.length) + text.slice(leading.length);
}

/**
 * One paragraph with every line's leading spaces kept: the first text after the start or after a
 * hard break begins a line.
 *
 * @param paragraph - a paragraph node
 * @returns a copy with those spaces made non-breaking
 */
function paragraphWithIndents(paragraph: EditorNode): EditorNode {
  let startsLine = true;
  const content = (paragraph.content ?? []).map((node) => {
    if (node.type === 'hardBreak') {
      startsLine = true;
      return node;
    }
    if (node.type !== 'text' || !startsLine) return node;
    startsLine = false;
    return { ...node, text: keepLeadingSpaces(node.text ?? '') };
  });
  return { ...paragraph, content };
}

/**
 * Keeps a poem's indents through Markdown: in each top-level paragraph (a stanza), the spaces
 * each line starts with become non-breaking spaces. Lists, quotes and headings are left as they
 * are.
 *
 * @param document - the editor's document
 * @returns a copy ready for editorDocumentToMarkdown()
 */
export function keepLineIndents(document: EditorNode): EditorNode {
  const content = (document.content ?? []).map((node) =>
    node.type === 'paragraph' ? paragraphWithIndents(node) : node,
  );
  return { ...document, content };
}

/**
 * Tab and Shift+Tab in a poem: indent or outdent the line, unless Escape asked to leave the text.
 *
 * @param editor - the editor
 * @param direction - 1 for Tab, -1 for Shift+Tab
 * @returns true when the key was the poem's
 */
function handlePoemTab(editor: Editor, direction: 1 | -1): boolean {
  const storage = editor.storage.poemMode;
  if (!storage.isPoem) return false;
  if (storage.tabLeaves) {
    storage.tabLeaves = false;
    return false;
  }
  return indentPoemLine(editor, direction);
}

/** Every how many lines a number shows in the margin (board D15: 5, 10, …), as the reader does. */
const NUMBER_EVERY = 5;

/**
 * Where each line of one stanza starts, and whether it holds words: the stanza's start and each
 * spot right after a hard break.
 *
 * @param stanza - a top-level paragraph
 * @param stanzaStart - the position of the paragraph's content
 * @returns the start of each line that holds words, in order
 */
function wordLineStarts(stanza: ProseMirrorNode, stanzaStart: number): number[] {
  const starts: number[] = [];
  let lineStart = stanzaStart;
  let lineHasWords = false;
  stanza.forEach((child, offset) => {
    // A hard break ends the line; the next one starts right after it.
    if (child.type.name === 'hardBreak') {
      if (lineHasWords) starts.push(lineStart);
      lineStart = stanzaStart + offset + child.nodeSize;
      lineHasWords = false;
      return;
    }
    if (child.isText && (child.text ?? '').trim() !== '') lineHasWords = true;
  });
  if (lineHasWords) starts.push(lineStart);
  return starts;
}

/** The small number drawn at a line's start (styled by `.tmc-poem-gutter-number`). */
function gutterNumber(lineNumber: number): HTMLElement {
  const element = document.createElement('span');
  element.className = 'tmc-poem-gutter-number';
  element.textContent = String(lineNumber);
  element.setAttribute('aria-hidden', 'true');
  element.contentEditable = 'false';
  return element;
}

/**
 * The line numbers of a poem in the editor: every fifth line with words, counted across stanzas
 * the way the reader counts them (lib/poemStanzas.ts in reading): empty lines don't count, and a
 * poem title inside the chapter (a level-3 heading) starts the count again.
 *
 * @param doc - the editor's document
 * @param isPoem - true while the chapter is a poem
 * @returns the decorations, none outside a poem
 */
export function poemLineNumbers(doc: ProseMirrorNode, isPoem: boolean): DecorationSet {
  if (!isPoem) return DecorationSet.empty;
  const decorations: Decoration[] = [];
  let count = 0;
  doc.forEach((block, offset) => {
    // Step 1: a poem title starts another poem; only paragraphs are stanzas.
    if (block.type.name === 'heading' && block.attrs.level === 3) count = 0;
    if (block.type.name !== 'paragraph') return;
    // Step 2: each line with words counts; every fifth gets its number at its start.
    for (const lineStart of wordLineStarts(block, offset + 1)) {
      count += 1;
      if (count % NUMBER_EVERY !== 0) continue;
      const lineNumber = count;
      decorations.push(
        Decoration.widget(lineStart, () => gutterNumber(lineNumber), {
          side: -1,
          key: `poem-line-${lineNumber}`,
          ignoreSelection: true,
        }),
      );
    }
  });
  return DecorationSet.create(doc, decorations);
}

/** The key of the paste plugin, so it can be found in the editor's state when debugging. */
const poemPasteKey = new PluginKey('poemPaste');

/**
 * The poem mode extension: Enter for a new line, a second Enter for a new stanza, Tab and
 * Shift+Tab for indents, and pasted lines kept. It does nothing while storage.isPoem is false, so prose editing is unchanged.
 */
export const PoemMode = Extension.create<Record<string, never>, PoemModeStorage>({
  name: 'poemMode',
  // Ahead of the paragraph's own Enter (TipTap's default priority is 100).
  priority: 1000,
  addStorage() {
    return { isPoem: false, tabLeaves: false };
  },
  addKeyboardShortcuts() {
    return {
      Enter: ({ editor }) => {
        // Step 1: only in poem mode, and only in a stanza (a paragraph at the top of the text).
        if (!this.storage.isPoem) return false;
        const { $from, empty } = editor.state.selection;
        if ($from.depth !== 1 || $from.parent.type.name !== 'paragraph') return false;
        // Step 2: an empty stanza splits as usual, so a new poem starts cleanly.
        if ($from.parent.content.size === 0) return false;
        // Step 3: Enter on a line that is still empty: that line becomes the gap between stanzas.
        if (empty && $from.nodeBefore?.type.name === 'hardBreak') {
          return editor
            .chain()
            .deleteRange({ from: $from.pos - 1, to: $from.pos })
            .splitBlock()
            .run();
        }
        // Step 4: otherwise a new line in the same stanza.
        return editor.commands.setHardBreak();
      },
      Tab: ({ editor }) => handlePoemTab(editor, 1),
      'Shift-Tab': ({ editor }) => handlePoemTab(editor, -1),
      // Escape lends the next Tab to the page, so the writer can leave the text (WCAG 2.1.2).
      Escape: () => {
        if (this.storage.isPoem) this.storage.tabLeaves = true;
        return false;
      },
    };
  },
  addProseMirrorPlugins() {
    const storage = this.storage;
    return [
      new Plugin({
        key: poemPasteKey,
        props: {
          // Board D15: every fifth line's number in the margin while writing a poem.
          decorations: (state) => poemLineNumbers(state.doc, storage.isPoem),
          // Any typing means Tab indents again (Escape only lends it for one press).
          handleTextInput: () => {
            storage.tabLeaves = false;
            return false;
          },
          // Plain text pasted into a poem keeps its lines and stanzas; in prose, ProseMirror's
          // own parser runs (an undefined answer hands over to it).
          clipboardTextParser: (text, _context, _plain, view) => {
            if (!storage.isPoem) return undefined as unknown as Slice;
            const schema = view.state.schema;
            const nodes = poemTextToParagraphs(text).map((paragraph) =>
              schema.nodeFromJSON(paragraph),
            );
            return new Slice(Fragment.fromArray(nodes), 1, 1);
          },
        },
      }),
    ];
  },
});
