/**
 * recipeSwitching: what happens to the words when a writer switches a chapter to Recipe or back
 * (COOK-2a, board K04: "Switching Recipe back to Prose keeps every word").
 *
 * - Prose, Poem or Play to Recipe: if the recipe is still empty, each paragraph of the text
 *   becomes a step, so nothing typed is lost (a note above the steps says so). A recipe that
 *   already has boxes filled keeps them.
 * - Recipe to a written layout: the text written from the recipe (headings, the ingredients list,
 *   numbered steps) goes into the editor, so the writer carries on from every word.
 * Once the database holds the Recipe layout, the recipe is saved again, so its fields are never
 * refused for arriving before the layout did.
 * Who calls it: ChapterEditorPage (useLoadedEditor), passing the result to useChapterLayout.
 * What it calls: the recipe's state (useRecipeFields) and the chapter editor (useChapterEditor).
 */
import type { Editor } from '@tiptap/react';

import type { ChapterLayout } from '../api/chapters';
import type { ChapterLayoutOptions } from '../hooks/useChapterLayout';
import type { RecipeFieldsState } from '../hooks/useRecipeFields';

/** The parts of the chapter editor a switch needs. */
export interface EditingForSwitch {
  editor: Editor | null;
  loadBody: (markdown: string) => void;
}

/** What the switch handlers need. */
export interface RecipeSwitchParts {
  recipe: RecipeFieldsState;
  /** Tells the autosave the draft changed. */
  markChanged: () => void;
  /** The chapter editor as it is now (read at the moment of the switch). */
  readEditing: () => EditingForSwitch;
  /** Called with the chapter's plain text after the words moved, for the word count. */
  onTextChanged: (plainText: string) => void;
}

/**
 * The layout's handlers for switching to and from Recipe.
 *
 * @param parts - the recipe, the autosave's markChanged, the editor and the word count update
 * @returns onSwitch and onSaved for useChapterLayout
 */
export function recipeSwitchHandlers(parts: RecipeSwitchParts): ChapterLayoutOptions {
  /** The writer switched: the words move to where the new layout shows them. */
  function onSwitch(next: ChapterLayout, before: ChapterLayout) {
    const editing = parts.readEditing();
    if (next === 'recipe' && before !== 'recipe') {
      // Paragraphs become steps only while the recipe is empty: filled boxes are never replaced.
      if (parts.recipe.isEmpty()) {
        parts.recipe.startFromText(editing.editor?.getText({ blockSeparator: '\n\n' }) ?? '');
      }
      parts.markChanged();
      return;
    }
    if (before === 'recipe' && next !== 'recipe') {
      editing.loadBody(parts.recipe.readMarkdown());
      parts.onTextChanged(editing.editor?.getText() ?? '');
      parts.markChanged();
    }
  }
  /** The database holds the new layout: a recipe's fields save now, if they hadn't yet. */
  function onSaved(saved: ChapterLayout) {
    if (saved === 'recipe') parts.markChanged();
  }
  return { onSwitch, onSaved };
}
