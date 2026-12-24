/**
 * recipeReading: what the recipe reader works out from a Recipe chapter's fields (COOK-2b,
 * board K01): reading the stored fields, the amount each ingredient shows at the chosen number
 * of servings, and the ticks a reader keeps on this device.
 *
 * Who calls it: the recipe reader's components (RecipeChapter and its parts).
 * What it calls: recipeFieldsSchema (src/schemas/layoutFields.ts), the amount helpers in
 * src/lib/recipe-amounts.ts and the browser's localStorage.
 */
import { formatQuantity, isRecipeUnit, scaleQuantity } from '@/lib/recipe-amounts';
import { recipeFieldsSchema, type RecipeFields } from '@/schemas/layoutFields';

/** One amount row of a recipe's ingredients, as stored. */
export type IngredientAmountRow = Exclude<RecipeFields['ingredients'][number], { heading: string }>;

/**
 * The recipe's fields from what get_chapter() answered.
 *
 * @param stored - get_chapter()'s layout_fields (any shape)
 * @returns the fields, or null when they can't be read or hold neither ingredients nor steps
 *   (the reader then shows the chapter's Markdown text instead)
 */
export function readRecipeFields(stored: unknown): RecipeFields | null {
  // Step 1: anything the schema refuses is treated as no fields at all.
  const parsed = recipeFieldsSchema.safeParse(stored ?? null);
  if (!parsed.success) return null;
  // Step 2: a recipe with nothing to cook from reads better as its text.
  const fields = parsed.data;
  if (fields.ingredients.length === 0 && fields.steps.length === 0) return null;
  return fields;
}

/**
 * The number of servings the recipe is written for, or 0 when the writer gave none (the scaler
 * then hides: there is nothing to scale from).
 *
 * @param fields - the recipe's fields
 * @returns the servings as written
 */
export function recipeServes(fields: RecipeFields): number {
  return fields.serves?.amount ?? 0;
}

/**
 * Bigger units a scaled amount moves up to, so 1500 g reads 1.5 kg (board K01's sample). "dl" is
 * left out on purpose: Nordic recipes measure flour and sugar in it, and a cook reads "12 dl
 * flour", never "1.2 l flour" (S1-E18-18).
 */
const LARGER_UNITS: Record<string, string> = { g: 'kg', ml: 'l' };

/** What it takes to write an amount: the scale, the language and the unit's words. */
export interface AmountWords {
  recipeServes: number;
  chosenServes: number;
  locale: string;
  /** The short word for a unit from the editor's list ("tsp", "linguriță"). */
  unitWord: (unit: string) => string;
}

/**
 * The amount column of one ingredient at the chosen servings ("250 g", "1.5 kg", "to taste").
 * A unit from the list reads in the reader's language; any other unit stays as the writer typed
 * it. An amount without a quantity (such as "to taste") never changes.
 *
 * @param row - the ingredient row
 * @param words - the scale, the language and the unit words
 * @returns the amount text, or "" when the row has neither a quantity nor a unit
 */
export function ingredientAmountText(row: IngredientAmountRow, words: AmountWords): string {
  // Step 1: scale the quantity from the recipe's servings to the reader's.
  let quantity = scaleQuantity(row.quantity, words.recipeServes, words.chosenServes);
  let unit = row.unit;
  // Step 2: 1000 g or more reads in kg, 1000 ml or more in l.
  const larger = unit === undefined ? undefined : LARGER_UNITS[unit];
  if (quantity !== undefined && larger !== undefined && quantity >= 1000) {
    quantity /= 1000;
    unit = larger;
  }
  // Step 3: the words, the number first.
  const unitText = unitWords(unit, words);
  const quantityText = quantity === undefined ? '' : formatQuantity(quantity, words.locale);
  return [quantityText, unitText].filter((part) => part !== '').join(' ');
}

/** A unit from the list in the reader's language; any other unit as the writer typed it. */
function unitWords(unit: string | undefined, words: AmountWords): string {
  if (unit === undefined) return '';
  if (isRecipeUnit(unit)) return words.unitWord(unit);
  return unit;
}

/** The localStorage key for one chapter's ticks. */
function ticksKey(chapterId: string, list: string): string {
  // A recipe's one list keeps the key it always had; a how-to's lists add their name (COOK-3b).
  return list === '' ? `recipe-ticks:${chapterId}` : `recipe-ticks:${chapterId}:${list}`;
}

/**
 * The ingredient rows this reader ticked on this device (board K01: "Ticks stay on this
 * device"). Storage can be blocked (private windows): the ticks then last only for the visit.
 *
 * @param chapterId - the chapter's ID
 * @param list - which list of a how-to ("materials", "tools", "steps"); "" for a recipe's one
 * @returns the ticked rows' places in the list
 */
export function readTicks(chapterId: string, list = ''): number[] {
  try {
    const stored = window.localStorage.getItem(ticksKey(chapterId, list));
    if (stored === null) return [];
    const parsed: unknown = JSON.parse(stored);
    if (!Array.isArray(parsed)) return [];
    return parsed.filter((value): value is number => Number.isInteger(value));
  } catch {
    return [];
  }
}

/**
 * Keeps the ticks on this device only; nothing is sent anywhere. No ticks removes the entry.
 *
 * @param chapterId - the chapter's ID
 * @param ticked - the ticked rows' places
 * @param list - which list of a how-to; "" for a recipe's one
 */
export function saveTicks(chapterId: string, ticked: readonly number[], list = ''): void {
  try {
    const key = ticksKey(chapterId, list);
    if (ticked.length === 0) window.localStorage.removeItem(key);
    else window.localStorage.setItem(key, JSON.stringify(ticked));
  } catch {
    // Storage blocked: the ticks stay on screen for this visit only.
  }
}
