/**
 * The poem editor's keys and buttons on the line with the caret (LAYOUTS-4; board D15). The tests
 * drive the real editor with its real extensions, so Tab and Shift+Tab are pressed as a writer
 * presses them.
 */
import { Editor } from '@tiptap/core';
import { afterEach, describe, expect, it } from 'vitest';

import type { EditorNode } from './chapterMarkdown';
import { chapterEditorExtensions } from './editorExtensions';
import { breakPoemStanza, indentPoemLine, poemCounts } from './poemCommands';

let editor: Editor | null = null;
afterEach(() => {
  editor?.destroy();
  editor = null;
});

/** A real editor in poem mode holding this HTML, the caret at the end. */
function poemEditor(html: string): Editor {
  editor = new Editor({
    extensions: chapterEditorExtensions({ openLinkDialog: () => undefined }),
    content: html,
  });
  editor.storage.poemMode.isPoem = true;
  editor.commands.focus('end');
  return editor;
}

/** The text of each line of the first stanza. */
function firstStanzaLines(current: Editor): string[] {
  const stanza = current.getJSON().content?.[0] as EditorNode;
  const lines = [''];
  for (const node of stanza.content ?? []) {
    if (node.type === 'hardBreak') lines.push('');
    else lines[lines.length - 1] += node.text ?? '';
  }
  return lines;
}

/** Presses a key in the editor, the way the browser hands it to ProseMirror. */
function press(current: Editor, key: string, shiftKey = false): void {
  const event = new KeyboardEvent('keydown', { key, shiftKey, bubbles: true, cancelable: true });
  current.view.someProp('handleKeyDown', (handler) => handler(current.view, event));
}

describe('indentPoemLine', () => {
  it('indents only the line with the caret, four spaces a step', () => {
    const current = poemEditor('<p>first line<br>second line</p>');
    expect(indentPoemLine(current, 1)).toBe(true);
    expect(firstStanzaLines(current)).toEqual(['first line', '    second line']);
  });

  it('stops at four steps', () => {
    const current = poemEditor('<p>a line</p>');
    for (let press = 0; press < 6; press += 1) indentPoemLine(current, 1);
    expect(firstStanzaLines(current)).toEqual([`${' '.repeat(16)}a line`]);
  });

  it('takes a step back, counting the non-breaking spaces a saved poem starts with', () => {
    const current = poemEditor(`<p>${'\u00a0'.repeat(8)}a line</p>`);
    indentPoemLine(current, -1);
    expect(firstStanzaLines(current)).toEqual([`${'\u00a0'.repeat(4)}a line`]);
    indentPoemLine(current, -1);
    indentPoemLine(current, -1);
    expect(firstStanzaLines(current)).toEqual(['a line']);
  });

  it('leaves a heading alone, so Tab does what it always does there', () => {
    const current = poemEditor('<h3>A title</h3>');
    expect(indentPoemLine(current, 1)).toBe(false);
  });
});

describe('Tab and Shift+Tab in a poem', () => {
  it('indents and outdents with the keys', () => {
    const current = poemEditor('<p>a line</p>');
    press(current, 'Tab');
    expect(firstStanzaLines(current)).toEqual(['    a line']);
    press(current, 'Tab', true);
    expect(firstStanzaLines(current)).toEqual(['a line']);
  });

  it('lets Tab leave the text after Escape, so the keyboard is never trapped', () => {
    const current = poemEditor('<p>a line</p>');
    press(current, 'Escape');
    press(current, 'Tab');
    expect(firstStanzaLines(current)).toEqual(['a line']);
  });

  it('does nothing in prose', () => {
    const current = poemEditor('<p>a line</p>');
    current.storage.poemMode.isPoem = false;
    press(current, 'Tab');
    expect(firstStanzaLines(current)).toEqual(['a line']);
  });
});

describe('breakPoemStanza', () => {
  it('starts a new stanza at the caret without leaving an empty line', () => {
    const current = poemEditor('<p>one<br>two</p>');
    // The caret after "one", just before the line break.
    current.commands.setTextSelection(4);
    expect(breakPoemStanza(current)).toBe(true);
    const stanzas = current.getJSON().content ?? [];
    expect(stanzas).toHaveLength(2);
    expect(stanzas.map((stanza) => stanza.content?.map((node) => node.type))).toEqual([
      ['text'],
      ['text'],
    ]);
  });
});

describe('poemCounts', () => {
  it('counts lines with words and stanzas, not titles or empty lines', () => {
    const document: EditorNode = {
      type: 'doc',
      content: [
        { type: 'heading', attrs: { level: 3 }, content: [{ type: 'text', text: 'Title' }] },
        {
          type: 'paragraph',
          content: [
            { type: 'text', text: 'one' },
            { type: 'hardBreak' },
            { type: 'text', text: 'two' },
            { type: 'hardBreak' },
          ],
        },
        { type: 'paragraph', content: [{ type: 'text', text: 'three' }] },
        { type: 'paragraph' },
      ],
    };
    expect(poemCounts(document)).toEqual({ lines: 3, stanzas: 2 });
  });
});
