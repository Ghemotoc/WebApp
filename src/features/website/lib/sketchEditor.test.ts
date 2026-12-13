/**
 * Tests for sketchEditor (Robert, 12 Dec 2026: the try-it editor's formatting is kept into
 * chapter 1).
 * Proves: each tool formats the text as the chapter editor stores it, a play's "NAME: words"
 * becomes a speech, and only allowed link addresses are set.
 * Who runs it: `npm test` (Vitest).
 */
import { Editor } from '@tiptap/core';
import { afterEach, describe, expect, it } from 'vitest';

import {
  activeSketchTools,
  runSketchTool,
  setSketchLink,
  sketchExtensions,
  sketchMarkdown,
} from './sketchEditor';

let editor: Editor | null = null;

/** A fresh editor holding one paragraph with the words selected. */
function editorWith(words: string): Editor {
  editor = new Editor({ extensions: sketchExtensions(), content: `<p>${words}</p>` });
  editor.commands.selectAll();
  return editor;
}

afterEach(() => editor?.destroy());

describe('sketchEditor', () => {
  it('stores Bold, Heading, Quote and List as the chapter Markdown', () => {
    const bold = editorWith('Floor seven');
    runSketchTool(bold, 'bold');
    expect(activeSketchTools(bold)).toContain('bold');
    expect(sketchMarkdown(bold.getJSON(), 'prose')).toBe('**Floor seven**');
    bold.destroy();

    const heading = editorWith('Part one');
    runSketchTool(heading, 'heading');
    expect(sketchMarkdown(heading.getJSON(), 'prose')).toBe('## Part one');
    heading.destroy();

    const quote = editorWith('A line');
    runSketchTool(quote, 'quote');
    expect(sketchMarkdown(quote.getJSON(), 'prose')).toBe('> A line');
    quote.destroy();

    const list = editorWith('Milk');
    runSketchTool(list, 'list');
    expect(sketchMarkdown(list.getJSON(), 'prose')).toMatch(/^[-*] Milk$/);
  });

  it('undoes the last change', () => {
    const undo = editorWith('Floor seven');
    runSketchTool(undo, 'bold');
    runSketchTool(undo, 'undo');
    expect(sketchMarkdown(undo.getJSON(), 'prose')).toBe('Floor seven');
  });

  it('turns a play line typed as NAME: words into a speech', () => {
    const play = editorWith('MARA: Who left the lift open?');
    expect(sketchMarkdown(play.getJSON(), 'play')).toBe('**MARA:** Who left the lift open?');
    expect(sketchMarkdown(play.getJSON(), 'prose')).toBe('MARA: Who left the lift open?');
  });

  it('sets only allowed link addresses, adding https when none is typed', () => {
    const link = editorWith('our site');
    expect(setSketchLink(link, 'javascript:alert(1)')).toBe(false);
    expect(setSketchLink(link, 'example.org')).toBe(true);
    expect(sketchMarkdown(link.getJSON(), 'prose')).toBe('[our site](https://example.org)');
  });
});
