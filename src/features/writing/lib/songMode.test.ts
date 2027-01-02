/**
 * Song lyrics in the real editor (S1-E3-27; board D34): the three buttons, "[Chorus]" typed and
 * pasted, the keys around a name, and the way from the editor to the stored text and back.
 */
import { Editor } from '@tiptap/core';
import { Slice } from '@tiptap/pm/model';
import { afterEach, describe, expect, it } from 'vitest';

import { layoutWordsFor } from '@/lib/layout-words';

import {
  editorDocumentToMarkdown,
  markdownToEditorDocument,
  type EditorNode,
} from './chapterMarkdown';
import { chapterEditorExtensions } from './editorExtensions';
import { currentSongPart, fromSongDocument, toggleSongPart, toSongDocument } from './songParts';
import { isSongChapter } from './songMode';

const words = layoutWordsFor('en');

let editor: Editor | null = null;
afterEach(() => {
  editor?.destroy();
  editor = null;
});

/** A real editor in poem mode with this stored text, the caret at the end. */
function songEditor(markdown: string, isSongStory = true): Editor {
  editor?.destroy();
  editor = new Editor({
    extensions: chapterEditorExtensions({ openLinkDialog: () => undefined }),
    content: toSongDocument(markdownToEditorDocument(markdown)),
  });
  editor.storage.poemMode.isPoem = true;
  editor.storage.songMode.isSongStory = isSongStory;
  editor.commands.focus('end');
  return editor;
}

/** The text as it would be saved now. */
function saved(target: Editor): string {
  return editorDocumentToMarkdown(fromSongDocument(target.getJSON() as EditorNode));
}

/** Presses a key in the editor, the way the browser hands it to ProseMirror. */
function press(target: Editor, key: string) {
  const event = new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true });
  target.view.someProp('handleKeyDown', (handler) => handler(target.view, event));
}

/** Puts pasted stanzas through the editor's paste rules and into the text. */
function paste(target: Editor, markdown: string) {
  const pasted = target.schema.nodeFromJSON(markdownToEditorDocument(markdown));
  let slice = new Slice(pasted.content, 1, 1);
  target.view.someProp('transformPasted', (change) => {
    slice = change(slice, target.view, false);
  });
  target.view.dispatch(target.state.tr.replaceSelection(slice));
}

describe('the Verse, Chorus and Bridge buttons', () => {
  it('name the stanza with the caret, and a verse counts itself', () => {
    const song = songEditor('The last tram leaves\n\nSo keep the light on\n\nThere’s glitter');
    toggleSongPart(song, 'verse', words);
    song.commands.setTextSelection(2);
    toggleSongPart(song, 'verse', words);
    expect(currentSongPart(song.state)?.name).toBe('Verse 1');
    expect(saved(song)).toContain('**\\[Verse 1\\]**');
    song.commands.focus('end');
    toggleSongPart(song, 'verse', words);
    toggleSongPart(song, 'verse', words);
    expect(currentSongPart(song.state)?.name).toBe('Verse 2');
  });

  it('change a name, and take it away when pressed again', () => {
    const song = songEditor('So keep the light on');
    toggleSongPart(song, 'bridge', words);
    toggleSongPart(song, 'chorus', words);
    expect(currentSongPart(song.state)?.name).toBe('Chorus');
    toggleSongPart(song, 'chorus', words);
    expect(saved(song)).toBe('So keep the light on');
  });
});

describe('typing a name', () => {
  it('"[Chorus]" and Enter name the next stanza, and the line before it stays a stanza', () => {
    const song = songEditor('The last line');
    press(song, 'Enter');
    song.commands.insertContent('[Chorus]');
    press(song, 'Enter');
    song.commands.insertContent('So keep the light on');
    const names = toSongDocument(markdownToEditorDocument(saved(song))).content ?? [];
    expect(names.map((node) => node.type)).toEqual(['paragraph', 'songPart', 'paragraph']);
  });

  it('keeps "[silence]" as a line of a poem that is no song', () => {
    const poem = songEditor('[silence]', false);
    expect(isSongChapter(poem)).toBe(false);
    press(poem, 'Enter');
    expect(currentSongPart(poem.state)).toBeNull();
    expect(poem.getText()).toContain('[silence]');
  });

  it('Enter in a name goes to its stanza, and Backspace goes back or removes an empty name', () => {
    const song = songEditor('So keep the light on');
    toggleSongPart(song, 'chorus', words);
    song.commands.setTextSelection(3);
    press(song, 'Enter');
    expect(song.state.selection.$from.parent.textContent).toBe('So keep the light on');
    press(song, 'Backspace');
    expect(song.state.selection.$from.parent.textContent).toBe('Chorus');
    song.commands.deleteRange({ from: 1, to: 7 });
    press(song, 'Backspace');
    expect(saved(song)).toBe('So keep the light on');
  });
});

describe('pasted lyrics', () => {
  it('get a name from each line in brackets', () => {
    const song = songEditor('');
    paste(
      song,
      '\\[Verse 1\\]\\\nThe last tram\\\nknows my name\n\n\\[Chorus\\]\\\nKeep the light on',
    );
    const blocks = (song.getJSON() as EditorNode).content ?? [];
    expect(blocks.map((node) => node.type)).toEqual([
      'songPart',
      'paragraph',
      'songPart',
      'paragraph',
    ]);
    expect(blocks[2]?.content?.[0]?.text).toBe('Chorus');
  });
});

describe('the stored text', () => {
  it('comes back the same after the editor opened and saved it', () => {
    const stored =
      '**\\[Verse 1\\]**\\\nThe last tram\\\nknows my name\n\nNo name here\n\n**\\[Outro\\]**';
    const first = saved(songEditor(stored));
    expect(saved(songEditor(first))).toBe(first);
    expect(first.replaceAll('\\[', '[').replaceAll('\\]', ']')).toContain('**[Verse 1]**');
    expect(first).toContain('No name here');
    expect(first).toContain('Outro');
  });

  it('drops an empty name and keeps its stanza', () => {
    const empty: EditorNode = {
      type: 'doc',
      content: [
        { type: 'songPart' },
        { type: 'paragraph', content: [{ type: 'text', text: 'Alone' }] },
      ],
    };
    expect(editorDocumentToMarkdown(fromSongDocument(empty))).toBe('Alone');
  });
});
