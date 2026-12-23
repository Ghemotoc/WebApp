/**
 * The fields of a recipe or how-to chapter (COOK-1; cookbooks brief YFJRH3naopEcA5ej2SaAQG, "The
 * Recipe layout" and "The How-to layout"), as the database stores them in
 * chapters.draft_layout_fields and published_layout_fields and get_chapter() returns them.
 *
 * The same rules as clean_layout_fields() and layout_fields_missing() in
 * supabase/migrations/…_cook1_recipe_and_how_to_fields.sql: the editor checks them before it
 * saves, so the writer sees what to fix beside the field, and the database checks them again.
 * Every field is plain text: screens draw it as text, never as HTML or Markdown (CLAUDE.md rule 8).
 * Who uses it: the recipe and how-to editor and reader (COOK-2, COOK-3), and the cook view and
 * print views (COOK-4).
 */
import { z } from 'zod';

/** The 14 allergens the EU lists (Regulation (EU) 1169/2011, Annex II), in that order. */
export const ALLERGENS = [
  'celery',
  'gluten',
  'crustaceans',
  'eggs',
  'fish',
  'lupin',
  'milk',
  'molluscs',
  'mustard',
  'nuts',
  'peanuts',
  'sesame',
  'soya',
  'sulphites',
] as const;

/** The diet ticks (board K04). */
export const DIETS = ['vegetarian', 'vegan', 'gluten_free'] as const;

/** A how-to's three levels: Easy, Some practice, Advanced. */
export const DIFFICULTIES = ['easy', 'some_practice', 'advanced'] as const;

/** The most minutes a recipe time or timer takes (30 days, for preserving). */
const MAXIMUM_RECIPE_MINUTES = 43200;

/** The most minutes a how-to takes, waiting included (a year, for drying or curing). */
const MAXIMUM_HOW_TO_MINUTES = 525600;

/** Whole minutes, within a limit. */
const minutesSchema = (highest: number) => z.number().int().min(0).max(highest);

/** One ingredient or material: quantity (scaled by the reader), unit as written, item, note. */
const amountRowSchema = z.object({
  quantity: z.number().min(0.0001).max(100000).optional(),
  unit: z.string().max(30).optional(),
  item: z.string().max(120).optional(),
  note: z.string().max(120).optional(),
});

/** A group heading among the ingredients ("For the dough"). */
const headingRowSchema = z.object({ heading: z.string().min(1).max(80) });

/**
 * One picture (S1-E3-14): the photo of the dish or the finished piece, or a step's picture. The ID
 * points at the picture's row in picture_checks and the alt text is required. The same picture is
 * in the chapter's text, which decides who gets the file (get_chapter()'s pictures).
 * An alt text the writer just emptied is refused when saving, with the message beside its field
 * (chapterDraftSchema and check_chapter_pictures()), so this schema doesn't refuse it again.
 */
const layoutPictureSchema = z.object({
  id: z.string().regex(/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/),
  alt: z.string().max(300),
});

/** A picture inside a recipe or how-to, as the screens hold it. */
export type LayoutPicture = z.infer<typeof layoutPictureSchema>;

/**
 * A recipe step, with an optional timer and picture. The words may be empty only beside a picture,
 * in a draft; publishing asks for them.
 */
const recipeStepSchema = z.object({
  text: z.string().max(2000),
  timer_minutes: z.number().int().min(1).max(MAXIMUM_RECIPE_MINUTES).optional(),
  picture: layoutPictureSchema.optional(),
});

/** A how-to step, with an optional check line ("the seam should lie flat") and picture. */
const howToStepSchema = z.object({
  text: z.string().max(2000),
  check: z.string().max(300).optional(),
  picture: layoutPictureSchema.optional(),
});

/** A recipe's fields; a draft may leave any of them out. */
export const recipeFieldsSchema = z.object({
  /** The photo of the dish. */
  picture: layoutPictureSchema.optional(),
  serves: z
    .object({
      amount: z.number().min(0.25).max(1000).optional(),
      unit: z.string().max(40).optional(),
    })
    .optional(),
  prep_minutes: minutesSchema(MAXIMUM_RECIPE_MINUTES).optional(),
  cook_minutes: minutesSchema(MAXIMUM_RECIPE_MINUTES).optional(),
  rest_minutes: minutesSchema(MAXIMUM_RECIPE_MINUTES).optional(),
  ingredients: z
    .array(z.union([headingRowSchema, amountRowSchema]))
    .max(100)
    .default([]),
  steps: z.array(recipeStepSchema).max(100).default([]),
  tips: z.array(z.string().max(300)).max(20).default([]),
  story_behind: z.string().max(4000).optional(),
  allergens: z.array(z.enum(ALLERGENS)).max(ALLERGENS.length).default([]),
  diet: z.array(z.enum(DIETS)).max(DIETS.length).default([]),
});

/** A recipe's fields as the screens hold them. */
export type RecipeFields = z.infer<typeof recipeFieldsSchema>;

/** A how-to's fields; a draft may leave any of them out. */
export const howToFieldsSchema = z.object({
  /** The photo of the finished piece. */
  picture: layoutPictureSchema.optional(),
  difficulty: z.enum(DIFFICULTIES).optional(),
  total_minutes: minutesSchema(MAXIMUM_HOW_TO_MINUTES).optional(),
  makes: z.string().max(120).optional(),
  risky_work: z.boolean().optional(),
  waiting_minutes: minutesSchema(MAXIMUM_HOW_TO_MINUTES).optional(),
  materials: z.array(amountRowSchema).max(100).default([]),
  tools: z.array(z.string().max(120)).max(40).default([]),
  safety_notes: z.string().max(1000).optional(),
  steps: z.array(howToStepSchema).max(100).default([]),
  story_behind: z.string().max(4000).optional(),
});

/** A how-to's fields as the screens hold them. */
export type HowToFields = z.infer<typeof howToFieldsSchema>;

/** The two layouts that carry fields. */
export type FieldLayout = 'recipe' | 'how_to';

/** True when an ingredient or material row names an item (a heading alone doesn't count). */
function hasItem(rows: readonly object[]): boolean {
  return rows.some((row) => 'item' in row && typeof row.item === 'string' && row.item !== '');
}

/** True when a step has words (a step with a picture alone isn't written yet). */
function hasWrittenStep(steps: readonly { text: string }[]): boolean {
  return steps.some((step) => step.text !== '');
}

/** The recipe fields still empty: serves, time (prep or cook), ingredients, steps. */
function missingRecipeFields(recipe: RecipeFields): string[] {
  const missing: string[] = [];
  if (recipe.serves?.amount === undefined) missing.push('serves');
  const hasTime = recipe.prep_minutes !== undefined || recipe.cook_minutes !== undefined;
  if (!hasTime) missing.push('time');
  if (!hasItem(recipe.ingredients)) missing.push('ingredients');
  if (!hasWrittenStep(recipe.steps)) missing.push('steps');
  return missing;
}

/** The how-to fields still empty: difficulty, time, materials, steps, safety notes for risky work. */
function missingHowToFields(howTo: HowToFields): string[] {
  const missing: string[] = [];
  if (howTo.difficulty === undefined) missing.push('difficulty');
  if (howTo.total_minutes === undefined) missing.push('time');
  if (!hasItem(howTo.materials)) missing.push('materials');
  if (!hasWrittenStep(howTo.steps)) missing.push('steps');
  // Sharp or power tools, heat or chemicals: the safety notes box is required (board K02).
  if (howTo.risky_work === true && !howTo.safety_notes) missing.push('safety_notes');
  return missing;
}

/**
 * The required fields still empty, in form order, the same as layout_fields_missing().
 * Recipe: serves, time (prep or cook), ingredients, steps. How-to: difficulty, time, materials,
 * steps.
 *
 * @param layout - recipe or how_to
 * @param fields - the fields, already read through the matching schema
 * @returns the missing field names; empty when the chapter can be published
 */
export function missingLayoutFields(
  layout: FieldLayout,
  fields: RecipeFields | HowToFields,
): string[] {
  // Read the fields through the layout's own schema, so every field has its type, then check.
  if (layout === 'recipe') return missingRecipeFields(recipeFieldsSchema.parse(fields));
  return missingHowToFields(howToFieldsSchema.parse(fields));
}
