/**
 * Tests for sketchLayoutCommands (Robert, 13 Dec 2026: the try-it editor changes with the layout).
 * Proves: in a poem Enter starts a new line and Enter twice a new stanza, and only while the
 * switch says Poem; a play's Direction brackets the line and takes the brackets off again;
 * Character puts "Name: " at the start of the line, which the kept chapter reads as a speech.
 * Who runs it: `npm test` (Vitest).
 */
import { Editor } from '@tiptap/core';
import { afterEach, describe, expect, it } from 'vitest';

import { sketchExtensions, sketchMarkdown } from './sketchEditor';
import { PoemSwitch, startPlaySpeech, togglePlayDirection } from './sketchLayoutCommands';

let editor: Editor | null = null;

/** A fresh editor holding one paragraph, with the caret at its end. */
function editorWith(words: string, poemSwitch = new PoemSwitch(false)): Editor {
  editor = new Editor({ extensions: sketchExtensions(poemSwitch), content: `<p>${words}</p>` });
  editor.commands.focus('end');
  return editor;
}

/** Presses Enter as a visitor would, through the editor's own key handling. */
function pressEnter(target: Editor): void {
  target.view.someProp('handleKeyDown', (handler) =>
    handler(target.view, new KeyboardEvent('keydown', { key: 'Enter' })),
  );
}

afterEach(() => editor?.destroy());

describe('sketchLayoutCommands', () => {
  it('in a poem, Enter starts a new line and Enter twice a new stanza', () => {
    const poem = editorWith('First line', new PoemSwitch(true));
    pressEnter(poem);
    poem.commands.insertContent('Second line');
    expect(poem.getJSON().content).toHaveLength(1);
    pressEnter(poem);
    pressEnter(poem);
    poem.commands.insertContent('New stanza');
    expect(poem.getJSON().content).toHaveLength(2);
  });

  it('in prose, Enter starts a new paragraph as before', () => {
    const prose = editorWith('First paragraph');
    pressEnter(prose);
    expect(prose.getJSON().content).toHaveLength(2);
  });

  it('brackets a play line as a direction and takes the brackets off again', () => {
    const play = editorWith('Mara comes in');
    togglePlayDirection(play);
    expect(play.getText()).toBe('(Mara comes in)');
    togglePlayDirection(play);
    expect(play.getText()).toBe('Mara comes in');
  });

  it('starts a speech with the name word, kept as a speech', () => {
    const play = editorWith('Where is the letter?');
    startPlaySpeech(play, 'Name');
    play.commands.insertContent('MARA');
    expect(play.getText()).toBe('MARA: Where is the letter?');
    expect(sketchMarkdown(play.getJSON(), 'play')).toBe('**MARA:** Where is the letter?');
  });
});
