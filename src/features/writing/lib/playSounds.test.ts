/**
 * Lines of sound and music in the real editor (S1-E3-26; board D35): the two buttons' kinds,
 * "SOUND:" typed and pasted, Enter and Tab, and the way to the stored text and back.
 */
import { Editor } from '@tiptap/core';
import { afterEach, describe, expect, it } from 'vitest';

import { layoutWordsFor } from '@/lib/layout-words';

import {
  editorDocumentToMarkdown,
  markdownToEditorDocument,
  type EditorNode,
} from './chapterMarkdown';
import { chapterEditorExtensions } from './editorExtensions';
import { currentPlayBlock, setPlayBlockKind } from './playCommands';
import { pastedParagraphToPlay, speechNode, toPlayDocument } from './playDocument';
import { hasSoundLines } from './playSounds';

const sound = { isAudioDrama: true, words: layoutWordsFor('en') };

let editor: Editor | null = null;
afterEach(() => {
  editor?.destroy();
  editor = null;
});

/** A real editor in play mode, holding these blocks, the caret at the end. */
function dramaEditor(content: EditorNode[], isAudioDrama = true): Editor {
  editor = new Editor({
    extensions: chapterEditorExtensions({ openLinkDialog: () => undefined }),
    content: { type: 'doc', content },
  });
  editor.storage.playMode.isPlay = true;
  editor.storage.playMode.sound = { ...sound, isAudioDrama };
  editor.commands.focus('end');
  return editor;
}

/** Presses a key in the editor, the way the browser hands it to ProseMirror. */
function press(target: Editor, key: string) {
  const event = new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true });
  target.view.someProp('handleKeyDown', (handler) => handler(target.view, event));
}

/** Types one piece of text through the editor's text input handlers. */
function type(target: Editor, text: string) {
  const { from, to } = target.state.selection;
  const handled = target.view.someProp('handleTextInput', (handler) =>
    handler(target.view, from, to, text, () => target.state.tr.insertText(text, from, to)),
  );
  if (handled !== true) target.view.dispatch(target.state.tr.insertText(text, from, to));
}

/** The text as it would be saved now. */
function saved(target: Editor): string {
  return editorDocumentToMarkdown(target.getJSON() as EditorNode).replace(/\\([[\]])/g, '$1');
}

/** The kind of block the caret is in now. */
const kindNow = (target: Editor) => currentPlayBlock(target.state)?.kind;

describe('a line of sound or music', () => {
  it('a button makes one from a speech, and Enter at its end starts the next name', () => {
    const drama = dramaEditor([speechNode('', [{ type: 'text', text: 'Wind.' }])]);
    setPlayBlockKind(drama, 'sound');
    expect(kindNow(drama)).toBe('sound');
    expect(saved(drama)).toBe('**[Sound]** Wind.');
    setPlayBlockKind(drama, 'music');
    expect(saved(drama)).toBe('**[Music]** Wind.');
    press(drama, 'Enter');
    expect(kindNow(drama)).toBe('name');
  });

  it('"SOUND:" typed as a name or in a plain line becomes one, as "SFX:" does', () => {
    const fromName = dramaEditor([speechNode('SOUND', [])]);
    setPlayBlockKind(fromName, 'name');
    type(fromName, ':');
    expect(kindNow(fromName)).toBe('sound');
    fromName.destroy();
    const fromLine = dramaEditor([{ type: 'paragraph', content: [{ type: 'text', text: 'SFX' }] }]);
    type(fromLine, ':');
    expect(kindNow(fromLine)).toBe('sound');
  });

  it('a play that is no audio drama keeps Music as a character', () => {
    const play = dramaEditor([speechNode('MUSIC', [])], false);
    setPlayBlockKind(play, 'name');
    type(play, ':');
    expect(kindNow(play)).toBe('line');
  });

  it('an empty one turns into the next speech, and is not stored', () => {
    const drama = dramaEditor([speechNode('', [])]);
    setPlayBlockKind(drama, 'sound');
    expect(saved(drama)).toBe('');
    press(drama, 'Enter');
    expect(kindNow(drama)).toBe('name');
  });

  it('pasted "SOUND: words" becomes one only in an audio drama', () => {
    const line: EditorNode = {
      type: 'paragraph',
      content: [{ type: 'text', text: 'SOUND: Three knocks, slow.' }],
    };
    expect(pastedParagraphToPlay(line, sound)).toMatchObject({
      type: 'playSound',
      attrs: { kind: 'sound', word: 'Sound' },
    });
    expect(pastedParagraphToPlay(line).type).not.toBe('playSound');
  });
});

describe('the stored text of an audio drama', () => {
  it('comes back the same after the editor opened and saved it', () => {
    const stored =
      '**[Sunet]** Vânt. *Foarte* tare.\n\n**Ines:** Ai auzit?\n\n**[Muzică]** O notă.';
    const document = toPlayDocument(markdownToEditorDocument(stored));
    expect(document.content?.map((node) => node.type)).toEqual([
      'playSound',
      'playSpeech',
      'playSound',
    ]);
    const drama = dramaEditor(document.content ?? [], false);
    expect(saved(drama)).toBe(stored);
    // An older audio drama keeps its buttons after the genre changed.
    expect(hasSoundLines(drama.state, { ...sound, isAudioDrama: false })).toBe(true);
  });
});
