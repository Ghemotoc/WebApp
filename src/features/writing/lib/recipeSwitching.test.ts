/**
 * Switching a chapter to Recipe and back keeps every word (COOK-2a, board K04).
 */
import { describe, expect, it, vi } from 'vitest';

import type { RecipeFieldsState } from '../hooks/useRecipeFields';

import { recipeSwitchHandlers, type EditingForSwitch } from './recipeSwitching';

/** A recipe state with only what the switch reads. */
function fakeRecipe(isEmpty: boolean) {
  return {
    isEmpty: () => isEmpty,
    startFromText: vi.fn(),
    readMarkdown: () => '## Steps\n\n1. Boil the water.',
  } as unknown as RecipeFieldsState & { startFromText: ReturnType<typeof vi.fn> };
}

/** A chapter editor with only what the switch reads. */
function fakeEditing(text: string) {
  const editing = {
    editor: { getText: () => text },
    loadBody: vi.fn(),
  };
  return editing as unknown as EditingForSwitch & { loadBody: ReturnType<typeof vi.fn> };
}

/** The handlers with spies for the autosave and the word count. */
function handlersFor(recipe: RecipeFieldsState, editing: EditingForSwitch) {
  const markChanged = vi.fn();
  const onTextChanged = vi.fn();
  const handlers = recipeSwitchHandlers({
    recipe,
    markChanged,
    readEditing: () => editing,
    onTextChanged,
  });
  return { ...handlers, markChanged, onTextChanged };
}

describe('recipeSwitchHandlers', () => {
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
});
