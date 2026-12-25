/**
 * Typing bold and italic signs in the real chapter editor (story S1-E3-22): signs around words
 * still format them, and a sum keeps its asterisks.
 */
import { Editor } from '@tiptap/core';
import { describe, expect, it } from 'vitest';

import { editorDocumentToMarkdown, type EditorNode } from './chapterMarkdown';
import { chapterEditorExtensions } from './editorExtensions';

/**
 * Types a text one character at a time in an empty chapter and gives back what is stored. Each
 * editor is closed before the answer: one left open looks at the page a moment later, when the test
 * page is already gone, and that fails the whole run.
 */
function storedAfterTyping(text: string): string {
  const chapter = new Editor({
    extensions: chapterEditorExtensions({ openLinkDialog: () => undefined }),
  });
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
  const stored = editorDocumentToMarkdown(chapter.getJSON() as EditorNode).trim();
  chapter.destroy();
  return stored;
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
