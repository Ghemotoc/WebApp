/**
 * Switching a chapter to Recipe or How-to and back keeps every word (COOK-2a, board K04;
 * COOK-3a, board K02).
 */
import { Editor } from '@tiptap/core';
import Document from '@tiptap/extension-document';
import Paragraph from '@tiptap/extension-paragraph';
import Text from '@tiptap/extension-text';
import { describe, expect, it, vi } from 'vitest';

import {
  fieldLayoutSwitchHandlers,
  isFieldLayout,
  type EditingForSwitch,
  type FieldLayoutState,
} from './fieldLayoutSwitching';
import { ChapterPictureNode } from './chapterPictureNode';

/** A field layout's state with only what the switch reads. */
function fakeFields(isEmpty: boolean, markdown = '## Steps\n\n1. Boil the water.') {
  return {
    isEmpty: () => isEmpty,
    startFromText: vi.fn(),
    readMarkdown: () => markdown,
  } as unknown as FieldLayoutState & { startFromText: ReturnType<typeof vi.fn> };
}

/** An empty how-to, for the tests about recipes. */
const fakeRecipe = (isEmpty: boolean) => fakeFields(isEmpty);

/** A chapter editor with only what the switch reads. */
function fakeEditing(text: string) {
  const editing = {
    editor: { getText: () => text },
    loadBody: vi.fn(),
  };
  return editing as unknown as EditingForSwitch & { loadBody: ReturnType<typeof vi.fn> };
}

/** The handlers with spies for the autosave and the word count. */
function handlersFor(
  recipe: FieldLayoutState,
  editing: EditingForSwitch,
  howTo: FieldLayoutState = fakeFields(true),
) {
  const markChanged = vi.fn();
  const onTextChanged = vi.fn();
  const handlers = fieldLayoutSwitchHandlers({
    fieldLayouts: { recipe, how_to: howTo },
    markChanged,
    readEditing: () => editing,
    onTextChanged,
  });
  return { ...handlers, markChanged, onTextChanged };
}

describe('fieldLayoutSwitchHandlers', () => {
  it('hands over a picture in the text as the stored text writes it (S1-E3-14)', () => {
    const pictureId = '0b8f4a52-6f3e-4a1d-9c55-2f6a7d1e8b01';
    const editor = new Editor({
      extensions: [Document, Paragraph, Text, ChapterPictureNode],
      content: {
        type: 'doc',
        content: [
          { type: 'paragraph', content: [{ type: 'text', text: 'Mix.' }] },
          { type: 'chapterPicture', attrs: { pictureId, alt: 'Dough' } },
        ],
      },
    });
    const recipe = fakeRecipe(true);
    const editing = { editor, loadBody: vi.fn() } as unknown as EditingForSwitch;
    handlersFor(recipe, editing).onSwitch?.('recipe', 'prose');
    expect(recipe.startFromText).toHaveBeenCalledWith(`Mix.\n\n![Dough](picture:${pictureId})`);
    editor.destroy();
  });

  it('turns the paragraphs into steps when an empty recipe takes over', () => {
    const recipe = fakeRecipe(true);
    const { onSwitch, markChanged } = handlersFor(recipe, fakeEditing('Chop.\n\nFry.'));
    onSwitch?.('recipe', 'prose');
    expect(recipe.startFromText).toHaveBeenCalledWith('Chop.\n\nFry.');
    expect(markChanged).toHaveBeenCalled();
  });

  it('never replaces a recipe that already has boxes filled', () => {
    const recipe = fakeRecipe(false);
    const { onSwitch } = handlersFor(recipe, fakeEditing('Chop.'));
    onSwitch?.('recipe', 'poem');
    expect(recipe.startFromText).not.toHaveBeenCalled();
  });

  it('loads the recipe text into the editor when switching back to a written layout', () => {
    const editing = fakeEditing('Boil the water.');
    const { onSwitch, onTextChanged, markChanged } = handlersFor(fakeRecipe(false), editing);
    onSwitch?.('prose', 'recipe');
    expect(editing.loadBody).toHaveBeenCalledWith('## Steps\n\n1. Boil the water.');
    expect(onTextChanged).toHaveBeenCalledWith('Boil the water.');
    expect(markChanged).toHaveBeenCalled();
  });

  it('leaves the words alone between two written layouts', () => {
    const editing = fakeEditing('A line.');
    const { onSwitch, markChanged } = handlersFor(fakeRecipe(true), editing);
    onSwitch?.('poem', 'prose');
    expect(editing.loadBody).not.toHaveBeenCalled();
    expect(markChanged).not.toHaveBeenCalled();
  });

  it('saves the recipe fields again once the database holds the Recipe layout', () => {
    const { onSaved, markChanged } = handlersFor(fakeRecipe(false), fakeEditing(''));
    onSaved?.('prose');
    expect(markChanged).not.toHaveBeenCalled();
    onSaved?.('recipe');
    expect(markChanged).toHaveBeenCalledTimes(1);
  });

  it('turns the paragraphs into steps when an empty guide takes over', () => {
    const howTo = fakeFields(true);
    const { onSwitch } = handlersFor(fakeRecipe(true), fakeEditing('Mark.\n\nCut.'), howTo);
    onSwitch?.('how_to', 'prose');
    expect(howTo.startFromText).toHaveBeenCalledWith('Mark.\n\nCut.');
  });

  it('carries a recipe into an empty guide through the editor text', () => {
    const editing = fakeEditing('Boil the water.');
    const howTo = fakeFields(true);
    const { onSwitch } = handlersFor(fakeRecipe(false), editing, howTo);
    onSwitch?.('how_to', 'recipe');
    expect(editing.loadBody).toHaveBeenCalledWith('## Steps\n\n1. Boil the water.');
    expect(howTo.startFromText).toHaveBeenCalledWith('Boil the water.');
  });

  it('does nothing when the layout stays the same', () => {
    const editing = fakeEditing('A line.');
    const { onSwitch, markChanged } = handlersFor(fakeRecipe(false), editing);
    onSwitch?.('recipe', 'recipe');
    expect(editing.loadBody).not.toHaveBeenCalled();
    expect(markChanged).not.toHaveBeenCalled();
  });

  it('saves a guide once the database holds the How-to layout', () => {
    const { onSaved, markChanged } = handlersFor(fakeRecipe(false), fakeEditing(''));
    onSaved?.('how_to');
    expect(markChanged).toHaveBeenCalledTimes(1);
  });
});

describe('isFieldLayout', () => {
  it('knows which layouts keep their words in boxes', () => {
    expect(
      ['prose', 'play', 'poem', 'recipe', 'how_to'].filter((layout) =>
        isFieldLayout(layout as 'prose'),
      ),
    ).toEqual(['recipe', 'how_to']);
  });
});
