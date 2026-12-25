/**
 * Typing bold and italic signs in the real chapter editor (story S1-E3-22): signs around words
 * still format them, and a sum keeps its asterisks.
 */
import { Editor } from '@tiptap/core';
import { afterEach, describe, expect, it } from 'vitest';

import { editorDocumentToMarkdown, type EditorNode } from './chapterMarkdown';
import { chapterEditorExtensions } from './editorExtensions';

let editor: Editor | null = null;
afterEach(() => {
  editor?.destroy();
  editor = null;
});

/** Types a text one character at a time in an empty chapter and gives back what is stored. */
function storedAfterTyping(text: string): string {
  const chapter = new Editor({
    extensions: chapterEditorExtensions({ openLinkDialog: () => undefined }),
  });
  editor = chapter;
  chapter.commands.focus('end');
  for (const character of text) {
    const { from, to } = chapter.state.selection;
    const handled = chapter.view.someProp('handleTextInput', (handler) =>
      handler(chapter.view, from, to, character, () =>
        chapter.state.tr.insertText(character, from, to),
      ),
    );
    if (handled !== true) chapter.view.dispatch(chapter.state.tr.insertText(character, from, to));
  }
  return editorDocumentToMarkdown(chapter.getJSON() as EditorNode).trim();
}

describe('typing emphasis signs', () => {
  it('a sum keeps its asterisks', () => {
    expect(storedAfterTyping('7 * 8 * 9')).toBe('7 \\* 8 \\* 9');
    expect(storedAfterTyping('a ** b ** c')).toBe('a \\*\\* b \\*\\* c');
    expect(storedAfterTyping('snake _ and _ tail')).toBe('snake \\_ and \\_ tail');
  });

  it('signs that touch the words still format them', () => {
    expect(storedAfterTyping('a *quiet* night')).toBe('a *quiet* night');
    expect(storedAfterTyping('_very quiet_')).toBe('*very quiet*');
    expect(storedAfterTyping('a **loud** night')).toBe('a **loud** night');
    expect(storedAfterTyping('*a*')).toBe('*a*');
  });
});
