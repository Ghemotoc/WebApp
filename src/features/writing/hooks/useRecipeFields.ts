/**
 * useRecipeFields: a Recipe chapter's fields while the writer fills them in (COOK-2a, board K04).
 *
 * It holds the recipe as typed (recipeDraft.ts), tells the autosave on every change, and gives the
 * autosave two reads at each save: the fields (save_chapter_layout_fields()) and the chapter's text
 * written from them (recipeToMarkdown), so publishing, word counts, search, the teaser and the
 * Word export keep working on a recipe exactly as on prose (docs/decisions.md, COOK-2a).
 * The problems ("Step 3 is empty", the missing parts) show only once the writer tries to publish
 * (design books item 9: say what is missing when the button is pressed, never grey it out).
 * Who calls it: ChapterEditorPage (useLoadedEditor). What it calls: recipeDraft.ts,
 * recipeMarkdown.ts and the editor's texts (editor.json, recipe.*).
 */
import { useRef, useState } from 'react';

import type { Json } from '@/lib/database.types';

import {
  isRecipeEmpty,
  recipeDraftFrom,
  recipeFieldsFrom,
  recipeProblems,
  stepsFromText,
  type RecipeDraft,
  type RecipeProblems,
} from '../lib/recipeDraft';
import { recipeToMarkdown, type RecipeTextLabels } from '../lib/recipeMarkdown';
import { useEditorTranslation } from '../registerEditorTranslations';

/** What the recipe boxes and the editor page need. */
export interface RecipeFieldsState {
  draft: RecipeDraft;
  /** What still keeps the recipe from going live, worked out from the draft. */
  problems: RecipeProblems;
  /** True once a publish was refused: the boxes then say what is missing. */
  isShowingProblems: boolean;
  /** True right after a written chapter's paragraphs became steps (the note above the steps). */
  cameFromText: boolean;
  /** A change: the next recipe from the current one. */
  update: (change: (draft: RecipeDraft) => RecipeDraft) => void;
  /** The fields to save, as save_chapter_layout_fields() takes them. */
  readFields: () => Json;
  /** The chapter's text written from the fields. */
  readMarkdown: () => string;
  /** True while nothing is filled in. */
  isEmpty: () => boolean;
  /** A written chapter's paragraphs become the steps (switching Prose to Recipe). */
  startFromText: (text: string) => void;
  /**
   * Checks the recipe before publishing.
   *
   * @returns true when it can go live; false after turning the problems on
   */
  checkBeforePublish: () => boolean;
}

/** What the hook needs. */
export interface RecipeFieldsOptions {
  /** chapters.draft_layout_fields as loaded. */
  saved: unknown;
  /** Called after every change, so the autosave knows (useAutosave.markChanged). */
  onChange: () => void;
}

/** The words the chapter's text is written with, in the writer's interface language. */
function useRecipeTextLabels(): () => RecipeTextLabels {
  const { t, i18n } = useEditorTranslation();
  return () => ({
    serves: t('recipe.servesAmount'),
    prep: t('recipe.prep'),
    cook: t('recipe.cook'),
    rest: t('recipe.rest'),
    ingredients: t('recipe.ingredients'),
    steps: t('recipe.steps'),
    tips: t('recipe.tips'),
    storyBehind: t('recipe.storyBehind'),
    contains: t('recipe.contains'),
    minutes: (minutes) => t('recipe.minutes', { count: minutes }),
    // A unit from the list reads in the interface language; anything else stays as typed.
    unit: (unit) => t(`recipe.units.${unit}`, { defaultValue: unit }),
    // "Contains: gluten, eggs": allergens and diets read in lower case inside the sentence.
    tick: (key) =>
      t(`recipe.allergens.${key}`, { defaultValue: t(`recipe.diets.${key}`) }).toLocaleLowerCase(
        i18n.language,
      ),
    locale: i18n.language,
  });
}

/**
 * Starts the recipe from what the chapter holds.
 *
 * @param options - the saved fields and the change callback
 * @returns the recipe, its problems and the actions on it
 */
export function useRecipeFields({ saved, onChange }: RecipeFieldsOptions): RecipeFieldsState {
  const [draft, setDraft] = useState(() => recipeDraftFrom(saved));
  const [isShowingProblems, setShowingProblems] = useState(false);
  const [cameFromText, setCameFromText] = useState(false);
  // The latest recipe, read by the autosave between renders (it saves on a timer).
  const draftRef = useRef(draft);
  const labels = useRecipeTextLabels();

  /** Keeps the new recipe on screen and for the next save. */
  function keep(next: RecipeDraft) {
    draftRef.current = next;
    setDraft(next);
    onChange();
  }

  /** A change from any box: worked out from the latest recipe, never a stale one. */
  function update(change: (current: RecipeDraft) => RecipeDraft) {
    keep(change(draftRef.current));
  }

  /** Paragraphs become steps, kept in order; the note above the steps says so. */
  function startFromText(text: string) {
    const steps = stepsFromText(text);
    if (steps.length === 0) return;
    setCameFromText(true);
    keep({ ...draftRef.current, steps });
  }

  /** True when the recipe can go live; otherwise the boxes start saying what is missing. */
  function checkBeforePublish(): boolean {
    const found = recipeProblems(draftRef.current);
    const isReady = found.missing.length === 0 && found.emptySteps.length === 0;
    setShowingProblems(!isReady);
    return isReady;
  }

  return {
    draft,
    problems: recipeProblems(draft),
    isShowingProblems,
    cameFromText,
    update,
    // The fields are plain JSON values (numbers, text, lists), so they pass as Json as they are.
    readFields: () => recipeFieldsFrom(draftRef.current) as unknown as Json,
    readMarkdown: () => recipeToMarkdown(recipeFieldsFrom(draftRef.current), labels()),
    isEmpty: () => isRecipeEmpty(draftRef.current),
    startFromText,
    checkBeforePublish,
  };
}
