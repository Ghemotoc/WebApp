/**
 * useFieldLayouts: the chapter's Layout (LAYOUTS-1: Prose, Play, Poem, Recipe, How-to) and the
 * boxes of the two field layouts, a Recipe's (COOK-2a, board K04) and a How-to's (COOK-3a, board
 * K02).
 *
 * Both field layouts keep their state from the start, so switching between them, or to Prose and
 * back, keeps every word (lib/fieldLayoutSwitching.ts). Only the chapter's current layout is
 * saved and checked: active() answers which one that is, or null for the written layouts.
 * Who calls it: ChapterEditorPage (useLoadedEditor).
 * What it calls: useRecipeFields, useHowToFields, useChapterLayout and fieldLayoutSwitchHandlers.
 */
import type { MyChapter } from '../api/chapters';
import { markdownToPlainText } from '../lib/chapterMarkdown';
import {
  fieldLayoutSwitchHandlers,
  isFieldLayout,
  type EditingForSwitch,
  type FieldLayoutState,
} from '../lib/fieldLayoutSwitching';

import { useChapterLayout } from './useChapterLayout';
import type { FieldsProblem } from './useChapterPublishing';
import { useHowToFields } from './useHowToFields';
import { useRecipeFields } from './useRecipeFields';

/** What the field layouts need from the loaded editor. */
export interface FieldLayoutLinks {
  /** Marks the draft as changed, so autosave saves it. */
  markChanged: () => void;
  /** The TipTap editor, read when the writer switches to or from a field layout. */
  readEditing: () => EditingForSwitch;
  /** Shows the word count of this plain text under the paper. */
  showWordsOf: (plainText: string) => void;
}

/** The problem a refused publish shows for each field layout (editor.json, problems.*). */
const INCOMPLETE_PROBLEM = {
  recipe: 'recipeIncomplete',
  how_to: 'howToIncomplete',
} as const satisfies Record<string, FieldsProblem>;

/**
 * Starts the Layout and both field layouts from the chapter as loaded.
 *
 * @param chapter - the chapter being edited
 * @param links - how to mark changes, reach the editor and show the word count
 * @returns recipe, howTo, layout, active() and checkBeforeLive() for the publish button
 */
export function useFieldLayouts(chapter: MyChapter, links: FieldLayoutLinks) {
  // Each change in a box is a change to the draft, and its words count.
  const recipe = useRecipeFields({
    saved: chapter.layout === 'recipe' ? chapter.draftLayoutFields : null,
    onChange: () => {
      links.markChanged();
      links.showWordsOf(markdownToPlainText(recipe.readMarkdown()));
    },
  });
  const howTo = useHowToFields({
    saved: chapter.layout === 'how_to' ? chapter.draftLayoutFields : null,
    onChange: () => {
      links.markChanged();
      links.showWordsOf(markdownToPlainText(howTo.readMarkdown()));
    },
  });
  const layout = useChapterLayout(
    chapter,
    fieldLayoutSwitchHandlers({
      fieldLayouts: { recipe, how_to: howTo },
      markChanged: links.markChanged,
      readEditing: links.readEditing,
      onTextChanged: links.showWordsOf,
    }),
  );
  /** The current layout's boxes, or null while the chapter is written in the editor. */
  function active(): FieldLayoutState | null {
    if (!isFieldLayout(layout.layout)) return null;
    return layout.layout === 'recipe' ? recipe : howTo;
  }
  /**
   * The field layout's own check before going live (COOK-2a, COOK-3a).
   *
   * @returns null when the chapter may go live, else the problem the publish shows
   */
  function checkBeforeLive(): FieldsProblem | null {
    const current = layout.layout;
    if (!isFieldLayout(current)) return null;
    return active()?.checkBeforePublish() === false ? INCOMPLETE_PROBLEM[current] : null;
  }
  return { recipe, howTo, layout, active, checkBeforeLive };
}
