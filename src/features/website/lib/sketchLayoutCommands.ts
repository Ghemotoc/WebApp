/**
 * sketchLayoutCommands: what the try-it editor's poem and play tools do (Robert, 13 Dec 2026:
 * "whenever you switch through the options like prose, poem, or play … the editor should change
 * too"). They copy the chapter editor's own layouts in a smaller form, with no extra node types,
 * so the text still turns into chapter Markdown with the chapter editor's converter:
 * - A poem: Enter starts a new line in the same stanza and Enter twice (or Stanza break) starts a
 *   new stanza, as in the chapter editor's poem mode (board D15); Poem title is a level 3 heading.
 * - A play: Act and Scene are level 2 and 3 headings, Character puts "Name: " at the start of the
 *   line (the chapter editor reads "MARA: words" as a speech), and Direction puts the line in
 *   brackets (the chapter editor reads a bracketed line as a stage direction, playMode.ts).
 * Who uses it: sketchEditor.ts (the tools' commands and the poem's Enter key).
 * What it calls: TipTap's commands only.
 */
import { Extension, type Editor } from '@tiptap/core';

/**
 * A poem's Enter: a new line in the same stanza, or a new stanza when the line before is empty.
 *
 * @param editor - the try-it editor
 * @returns true when it handled the key, false to leave it to TipTap (a heading, a selection)
 */
function poemEnter(editor: Editor): boolean {
  const { $from, empty } = editor.state.selection;
  // Only a plain caret in a paragraph; a heading or a selection keeps TipTap's own Enter.
  if (!empty || $from.parent.type.name !== 'paragraph') return false;
  // Enter twice: the line break just typed comes out and a new stanza starts.
  if ($from.nodeBefore?.type.name === 'hardBreak') {
    const breakStart = $from.pos - 1;
    return editor
      .chain()
      .command(({ tr }) => {
        tr.delete(breakStart, $from.pos);
        return true;
      })
      .splitBlock()
      .run();
  }
  // Enter once: a new line inside the stanza.
  return editor.commands.setHardBreak();
}

/** Whether the poem's Enter key is on: the screen flips it when the layout changes. */
export class PoemSwitch {
  private isOn: boolean;

  constructor(isOn: boolean) {
    this.isOn = isOn;
  }

  /** Turns the poem's Enter key on (Poem) or off (Prose, Play). */
  set(isOn: boolean): void {
    this.isOn = isOn;
  }

  /** True while the layout is Poem. */
  isPoem(): boolean {
    return this.isOn;
  }
}

/**
 * The poem's Enter key, on only while the switch says Poem.
 *
 * @param poemSwitch - asked on each key press, so a change of layout needs no new editor
 * @returns the extension
 */
export function sketchPoemLines(poemSwitch: PoemSwitch) {
  return Extension.create({
    name: 'sketchPoemLines',
    addKeyboardShortcuts() {
      return { Enter: ({ editor }) => (poemSwitch.isPoem() ? poemEnter(editor) : false) };
    },
  });
}

/**
 * Character: "Name: " at the start of the line, with the word Name selected, so typing the
 * character's name replaces it.
 *
 * @param editor - the try-it editor
 * @param nameWord - the word typed in for the name ("Name", in the visitor's language)
 */
export function startPlaySpeech(editor: Editor, nameWord: string): void {
  const lineStart = editor.state.selection.$from.start();
  const lineText = editor.state.selection.$from.parent.textContent;
  // A line that already starts with a name keeps it.
  if (/^[^:]{1,40}:/.test(lineText)) return;
  editor
    .chain()
    .focus()
    .insertContentAt(lineStart, `${nameWord}: `)
    .setTextSelection({ from: lineStart, to: lineStart + nameWord.length })
    .run();
}

/**
 * Direction: puts the line in brackets, or takes the brackets off when it has them.
 *
 * @param editor - the try-it editor
 */
export function togglePlayDirection(editor: Editor): void {
  const { $from } = editor.state.selection;
  const lineStart = $from.start();
  const lineEnd = $from.end();
  const lineText = $from.parent.textContent;
  // Already a direction: take the two brackets off, the closing one first.
  if (lineText.startsWith('(') && lineText.endsWith(')') && lineText.length >= 2) {
    editor
      .chain()
      .focus()
      .deleteRange({ from: lineEnd - 1, to: lineEnd })
      .deleteRange({ from: lineStart, to: lineStart + 1 })
      .run();
    return;
  }
  // Otherwise wrap it. An empty line keeps the caret between the brackets, ready to type; a
  // line with words puts it after the closing bracket, so Enter starts the next line cleanly.
  const caret = lineText === '' ? lineStart + 1 : lineEnd + 2;
  editor
    .chain()
    .focus()
    .insertContentAt(lineEnd, ')')
    .insertContentAt(lineStart, '(')
    .setTextSelection(caret)
    .run();
}

/**
 * Stanza break: a new stanza from the caret.
 *
 * @param editor - the try-it editor
 */
export function breakSketchStanza(editor: Editor): void {
  editor.chain().focus().splitBlock().run();
}
