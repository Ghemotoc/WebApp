/**
 * recipeMarkdown: a Recipe chapter's fields written out as the chapter's Markdown text (COOK-2).
 *
 * Why: a chapter keeps its Markdown text beside the fields (COOK-1). For a recipe that text is the
 * recipe itself, written out from the fields on every save, so everything that reads the text
 * keeps working without knowing about recipes: publishing needs words (publish_chapter() refuses an
 * empty text), the word count, search, the teaser visitors get before signing in, Download my data
 * and the Word export. Switching a recipe back to Prose loads this text into the editor, so every
 * word stays (board K04).
 * Who calls it: useRecipeFields (the editor's state) and its tests.
 * What it calls: escapeMarkdownText() (chapterMarkdown.ts), so the writer's words stay words and
 * never turn into formatting (rule 8).
 */
import { formatQuantity } from '@/lib/recipe-amounts';
import type { RecipeFields } from '@/schemas/layoutFields';

import { escapeMarkdownText } from './chapterMarkdown';
import { numberedStepBlocks, pictureBlock } from './layoutPictureMarkdown';

/** The words the text needs, in the writer's interface language (editor.json, recipe.*). */
export interface RecipeTextLabels {
  serves: string;
  prep: string;
  cook: string;
  rest: string;
  ingredients: string;
  steps: string;
  tips: string;
  storyBehind: string;
  contains: string;
  /** "12 min" for a number of minutes. */
  minutes: (minutes: number) => string;
  /** A unit as readers see it ("tbsp", "to taste"); a unit the writer typed comes back as is. */
  unit: (unit: string) => string;
  /** An allergen or diet name ("gluten", "Vegetarian"). */
  tick: (key: string) => string;
  /** The interface language, for numbers ("0,5" in Romanian). */
  locale: string;
}

/** One line of text with new lines joined into spaces (a list item can't hold a new line). */
function oneLine(text: string): string {
  return escapeMarkdownText(text.replace(/\s+/g, ' ').trim());
}

/** "Serves 4 · Prep 30 min · Cook 15 min". */
function factsLine(fields: RecipeFields, labels: RecipeTextLabels): string | null {
  const parts: string[] = [];
  if (fields.serves?.amount !== undefined) {
    const amount = formatQuantity(fields.serves.amount, labels.locale);
    const unit = fields.serves.unit === undefined ? '' : ` ${fields.serves.unit}`;
    parts.push(`${labels.serves} ${amount}${unit}`);
  }
  if (fields.prep_minutes !== undefined) {
    parts.push(`${labels.prep} ${labels.minutes(fields.prep_minutes)}`);
  }
  if (fields.cook_minutes !== undefined) {
    parts.push(`${labels.cook} ${labels.minutes(fields.cook_minutes)}`);
  }
  if (fields.rest_minutes !== undefined) {
    parts.push(`${labels.rest} ${labels.minutes(fields.rest_minutes)}`);
  }
  return parts.length === 0 ? null : oneLine(parts.join(' · '));
}

/** One ingredient row: "500 g floury potatoes (boiled)". */
function ingredientLine(
  row: Exclude<RecipeFields['ingredients'][number], { heading: string }>,
  labels: RecipeTextLabels,
): string {
  const words: string[] = [];
  if (row.quantity !== undefined) words.push(formatQuantity(row.quantity, labels.locale));
  if (row.unit !== undefined) words.push(labels.unit(row.unit));
  if (row.item !== undefined) words.push(row.item);
  if (row.note !== undefined) words.push(`(${row.note})`);
  return `- ${oneLine(words.join(' '))}`;
}

/** The ingredients: group headings as level-3 headings, rows as a bulleted list. */
function ingredientBlock(fields: RecipeFields, labels: RecipeTextLabels): string[] {
  if (fields.ingredients.length === 0) return [];
  const blocks = [`## ${oneLine(labels.ingredients)}`];
  let list: string[] = [];
  for (const row of fields.ingredients) {
    if ('heading' in row) {
      if (list.length > 0) blocks.push(list.join('\n'));
      list = [];
      blocks.push(`### ${oneLine(row.heading)}`);
      continue;
    }
    list.push(ingredientLine(row, labels));
  }
  if (list.length > 0) blocks.push(list.join('\n'));
  return blocks;
}

/** The steps as a numbered list, each timer after its step ("1. Simmer. (12 min)"), then its picture. */
function stepBlock(fields: RecipeFields, labels: RecipeTextLabels): string[] {
  if (fields.steps.length === 0) return [];
  const steps = fields.steps.map((step) => {
    const words = [step.text];
    if (step.timer_minutes !== undefined) words.push(`(${labels.minutes(step.timer_minutes)})`);
    return { words: oneLine(words.join(' ')), picture: step.picture };
  });
  return [`## ${oneLine(labels.steps)}`, ...numberedStepBlocks(steps)];
}

/** The tips as a bulleted list. */
function tipBlock(fields: RecipeFields, labels: RecipeTextLabels): string[] {
  if (fields.tips.length === 0) return [];
  return [`## ${oneLine(labels.tips)}`, fields.tips.map((tip) => `- ${oneLine(tip)}`).join('\n')];
}

/** The story behind it, its paragraphs kept. */
function storyBlock(fields: RecipeFields, labels: RecipeTextLabels): string[] {
  if (fields.story_behind === undefined) return [];
  const paragraphs = fields.story_behind
    .split(/\n\s*\n/)
    .map((paragraph) => oneLine(paragraph))
    .filter((paragraph) => paragraph !== '');
  return [`## ${oneLine(labels.storyBehind)}`, ...paragraphs];
}

/** "Contains: gluten, eggs · Vegetarian": only what the writer ticked (board K04). */
function ticksLine(fields: RecipeFields, labels: RecipeTextLabels): string[] {
  const parts: string[] = [];
  if (fields.allergens.length > 0) {
    parts.push(`${labels.contains}: ${fields.allergens.map(labels.tick).join(', ')}`);
  }
  parts.push(...fields.diet.map(labels.tick));
  return parts.length === 0 ? [] : [oneLine(parts.join(' · '))];
}

/**
 * The recipe as Markdown, in the order readers meet it (board K01): the photo of the dish
 * (S1-E3-14), facts, ingredients, steps,
 * tips, the story behind it, then the allergens and diet.
 *
 * @param fields - the tidied fields (recipeFieldsFrom())
 * @param labels - the words, in the writer's interface language
 * @returns the Markdown; empty when nothing is filled in
 */
export function recipeToMarkdown(fields: RecipeFields, labels: RecipeTextLabels): string {
  const facts = factsLine(fields, labels);
  const blocks = [
    ...pictureBlock(fields.picture),
    ...(facts === null ? [] : [facts]),
    ...ingredientBlock(fields, labels),
    ...stepBlock(fields, labels),
    ...tipBlock(fields, labels),
    ...storyBlock(fields, labels),
    ...ticksLine(fields, labels),
  ];
  return blocks.join('\n\n');
}
