/**
 * recipeDraft: a Recipe chapter's fields as the editor holds them while the writer types (COOK-2,
 * board K04), and the steps between that and the saved fields (src/schemas/layoutFields.ts).
 *
 * Why a separate shape: the editor keeps every field as typed text (an amount of "1 1/2", an empty
 * step the writer just added) and gives each row a key so React keeps the right row when one moves.
 * The saved fields are the tidied version: numbers, no empty rows, as save_chapter_layout_fields()
 * stores them.
 * Who calls it: useRecipeFields (the editor's state) and its tests.
 * What it calls: the zod schema in src/schemas/layoutFields.ts and parseQuantity()
 * (src/lib/recipe-amounts.ts).
 */
import { parseQuantity } from '@/lib/recipe-amounts';
import {
  missingLayoutFields,
  recipeFieldsSchema,
  type ALLERGENS,
  type DIETS,
  type RecipeFields,
} from '@/schemas/layoutFields';

/** One of the 14 EU allergens a writer can tick (Regulation 1169/2011, Annex II). */
export type Allergen = (typeof ALLERGENS)[number];

/** One of the three diets a writer can tick. */
export type Diet = (typeof DIETS)[number];

/** An ingredient row as typed: an amount, its unit, the item and a short note. */
export interface IngredientItemDraft {
  key: string;
  kind: 'item';
  quantity: string;
  unit: string;
  item: string;
  note: string;
}

/** A group heading among the ingredients ("Dough", "Filling"). */
export interface IngredientHeadingDraft {
  key: string;
  kind: 'heading';
  heading: string;
}

/** One row of the ingredients list. */
export type IngredientDraft = IngredientItemDraft | IngredientHeadingDraft;

/** A step as typed, with its optional timer in minutes. */
export interface StepDraft {
  key: string;
  text: string;
  timer: string;
}

/** A tip as typed. */
export interface TipDraft {
  key: string;
  text: string;
}

/** The whole recipe as the editor holds it. */
export interface RecipeDraft {
  servesAmount: string;
  servesUnit: string;
  prepMinutes: string;
  cookMinutes: string;
  restMinutes: string;
  ingredients: IngredientDraft[];
  steps: StepDraft[];
  tips: TipDraft[];
  storyBehind: string;
  allergens: Allergen[];
  diet: Diet[];
}

/** What still keeps the recipe from going live: required parts, and steps left empty. */
export interface RecipeProblems {
  /** serves, time, ingredients or steps (layout_fields_missing()'s names). */
  missing: string[];
  /** The numbers (from 1) of the steps with no words. */
  emptySteps: number[];
}

/** The most steps a recipe holds (layout_steps(): 100). */
export const MAXIMUM_RECIPE_STEPS = 100;

/** The most characters a step holds (layout_steps(): 2,000). */
export const MAXIMUM_STEP_LENGTH = 2000;

let nextKey = 0;

/**
 * A new key for a row, unique while the page is open.
 *
 * @returns a key such as "row-12"
 */
export function newRowKey(): string {
  nextKey += 1;
  return `row-${nextKey}`;
}

/** A whole number as text, or "" when there is none. */
function numberText(value: number | undefined): string {
  return value === undefined ? '' : String(value);
}

/**
 * The editor's rows from the saved ingredient rows.
 *
 * @param rows - the saved rows: headings or amount rows
 * @returns the rows with keys and typed text
 */
function ingredientDrafts(rows: RecipeFields['ingredients']): IngredientDraft[] {
  return rows.map((row) => {
    if ('heading' in row) return { key: newRowKey(), kind: 'heading', heading: row.heading };
    return {
      key: newRowKey(),
      kind: 'item',
      quantity: numberText(row.quantity),
      unit: row.unit ?? '',
      item: row.item ?? '',
      note: row.note ?? '',
    };
  });
}

/**
 * The editor's recipe from what the database holds.
 *
 * @param saved - chapters.draft_layout_fields, or null for a chapter that has none yet
 * @returns the recipe as typed text; an empty recipe when there is nothing, or nothing readable
 */
export function recipeDraftFrom(saved: unknown): RecipeDraft {
  // Step 1: read what is stored through the schema; anything unreadable starts empty.
  const parsed = recipeFieldsSchema.safeParse(saved ?? {});
  const fields = parsed.success ? parsed.data : recipeFieldsSchema.parse({});
  // Step 2: every number becomes text, every row gets a key.
  return {
    servesAmount: numberText(fields.serves?.amount),
    servesUnit: fields.serves?.unit ?? '',
    prepMinutes: numberText(fields.prep_minutes),
    cookMinutes: numberText(fields.cook_minutes),
    restMinutes: numberText(fields.rest_minutes),
    ingredients: ingredientDrafts(fields.ingredients),
    steps: fields.steps.map((step) => ({
      key: newRowKey(),
      text: step.text,
      timer: numberText(step.timer_minutes),
    })),
    tips: fields.tips.map((text) => ({ key: newRowKey(), text })),
    storyBehind: fields.story_behind ?? '',
    allergens: [...fields.allergens],
    diet: [...fields.diet],
  };
}

/**
 * Whole minutes from a typed field.
 *
 * @param typed - the field's text
 * @returns the minutes, or undefined when the field is empty or not a whole number
 */
export function parseMinutes(typed: string): number | undefined {
  const text = typed.trim();
  if (!/^\d+$/.test(text)) return undefined;
  return Number(text);
}

/** The text, trimmed, or undefined when nothing is left. */
function textOrNothing(typed: string): string | undefined {
  const text = typed.trim();
  return text === '' ? undefined : text;
}

/**
 * The saved ingredient rows: headings and amount rows, with empty rows left out.
 *
 * @param rows - the editor's rows
 * @returns the rows as save_chapter_layout_fields() takes them
 */
function savedIngredients(rows: IngredientDraft[]): RecipeFields['ingredients'] {
  const saved: RecipeFields['ingredients'] = [];
  for (const row of rows) {
    if (row.kind === 'heading') {
      const heading = textOrNothing(row.heading);
      if (heading !== undefined) saved.push({ heading });
      continue;
    }
    const amountRow = {
      quantity: parseQuantity(row.quantity),
      unit: textOrNothing(row.unit),
      item: textOrNothing(row.item),
      note: textOrNothing(row.note),
    };
    // A row with nothing in it is a row the writer added and left: it isn't saved.
    if (Object.values(amountRow).some((value) => value !== undefined)) saved.push(amountRow);
  }
  return saved;
}

/**
 * The fields to save: numbers read, text trimmed, empty rows, steps and tips left out.
 *
 * @param draft - the recipe as the editor holds it
 * @returns the fields, valid for recipeFieldsSchema
 */
export function recipeFieldsFrom(draft: RecipeDraft): RecipeFields {
  const servesAmount = parseQuantity(draft.servesAmount);
  const servesUnit = textOrNothing(draft.servesUnit);
  return {
    serves:
      servesAmount === undefined && servesUnit === undefined
        ? undefined
        : { amount: servesAmount, unit: servesUnit },
    prep_minutes: parseMinutes(draft.prepMinutes),
    cook_minutes: parseMinutes(draft.cookMinutes),
    rest_minutes: parseMinutes(draft.restMinutes),
    ingredients: savedIngredients(draft.ingredients),
    steps: draft.steps
      .filter((step) => step.text.trim() !== '')
      .map((step) => ({ text: step.text.trim(), timer_minutes: positiveMinutes(step.timer) })),
    tips: draft.tips.map((tip) => tip.text.trim()).filter((tip) => tip !== ''),
    story_behind: textOrNothing(draft.storyBehind),
    allergens: [...draft.allergens],
    diet: [...draft.diet],
  };
}

/** A step's timer: whole minutes above zero, or undefined. */
function positiveMinutes(typed: string): number | undefined {
  const minutes = parseMinutes(typed);
  return minutes === undefined || minutes === 0 ? undefined : minutes;
}

/**
 * What still keeps the recipe from going live (board K04: "Publish is refused while a step is
 * empty, with the step named beside it"; the required parts match layout_fields_missing()).
 *
 * @param draft - the recipe as the editor holds it
 * @returns the missing parts and the empty steps' numbers
 */
export function recipeProblems(draft: RecipeDraft): RecipeProblems {
  const emptySteps = draft.steps.flatMap((step, index) =>
    step.text.trim() === '' ? [index + 1] : [],
  );
  return { missing: missingLayoutFields('recipe', recipeFieldsFrom(draft)), emptySteps };
}

/**
 * True when nothing in the recipe is filled in yet.
 *
 * @param draft - the recipe as the editor holds it
 * @returns true for an empty recipe
 */
export function isRecipeEmpty(draft: RecipeDraft): boolean {
  const fields = recipeFieldsFrom(draft);
  return (
    fields.serves === undefined &&
    fields.prep_minutes === undefined &&
    fields.cook_minutes === undefined &&
    fields.rest_minutes === undefined &&
    fields.ingredients.length === 0 &&
    fields.steps.length === 0 &&
    fields.tips.length === 0 &&
    fields.story_behind === undefined
  );
}

/**
 * A list with one row moved up or down (board K04: Move up and Move down on every row, WCAG
 * 2.5.7: dragging is never the only way).
 *
 * @param rows - the list
 * @param index - the row's place
 * @param step - -1 to move up, 1 to move down
 * @returns a new list; the same rows when the move would leave the list
 */
export function moveRow<Row>(rows: readonly Row[], index: number, step: -1 | 1): Row[] {
  const target = index + step;
  if (index < 0 || index >= rows.length || target < 0 || target >= rows.length) return [...rows];
  const moved = [...rows];
  const [row] = moved.splice(index, 1);
  moved.splice(target, 0, row as Row);
  return moved;
}

/**
 * Steps from text a chapter already had, one step a paragraph, when a writer switches a written
 * chapter to the Recipe layout: every word stays (board K04 keeps words when switching back, so
 * the switch there keeps them too). A paragraph longer than a step's limit is split.
 *
 * @param text - the chapter's text, paragraphs separated by blank lines
 * @returns the steps, at most 100
 */
export function stepsFromText(text: string): StepDraft[] {
  const paragraphs = text
    .split(/\n\s*\n/)
    .map((paragraph) => paragraph.replace(/\s+/g, ' ').trim())
    .filter((paragraph) => paragraph !== '');
  const pieces = paragraphs.flatMap((paragraph) => splitLongText(paragraph, MAXIMUM_STEP_LENGTH));
  // Past 100 steps the rest join the last one, so nothing is dropped (up to its own limit).
  const kept = pieces.slice(0, MAXIMUM_RECIPE_STEPS);
  return kept.map((piece) => ({ key: newRowKey(), text: piece, timer: '' }));
}

/** A paragraph cut into pieces of at most `limit` characters, at spaces where it can be. */
function splitLongText(paragraph: string, limit: number): string[] {
  const pieces: string[] = [];
  let rest = paragraph;
  while (rest.length > limit) {
    const space = rest.lastIndexOf(' ', limit);
    const cut = space > 0 ? space : limit;
    pieces.push(rest.slice(0, cut).trim());
    rest = rest.slice(cut).trim();
  }
  if (rest !== '') pieces.push(rest);
  return pieces;
}
