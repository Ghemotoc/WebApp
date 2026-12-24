/**
 * Recipe amounts and times: the servings scaler's sums and the words for an amount or a time
 * (COOK-2; board K01-RecipeChapter: "The scaler changes every amount (500 g becomes 250 g at 2
 * servings); amounts the writer marks as 'to taste' never change").
 *
 * Pure functions with no React or translation code, so the reader, the editor's preview and the
 * cook view (COOK-4) all scale the same way and the unit tests read them directly.
 * Who calls it: the recipe reader (RecipeIngredients, RecipeFacts) and the recipe editor
 * (RecipeFactsEditor, for the worked-out total). What it calls: Intl.NumberFormat only.
 */

/**
 * The units the editor offers (board K04); "to_taste" is an amount that never scales. "dl" is for
 * the kitchens of Sweden, Norway and Denmark, where recipes measure in it (S1-E18-18).
 */
export const RECIPE_UNITS = [
  'g',
  'kg',
  'ml',
  'dl',
  'l',
  'tsp',
  'tbsp',
  'cup',
  'piece',
  'to_taste',
] as const;

/** One of the units the editor offers. */
export type RecipeUnit = (typeof RECIPE_UNITS)[number];

/** The fewest and most servings the scaler goes to. */
export const LOWEST_SERVINGS = 1;
export const HIGHEST_SERVINGS = 99;

/**
 * True when the text is one of the editor's units, so the screen can show its translated word;
 * anything else a writer typed before is shown as written.
 *
 * @param unit - the stored unit
 * @returns whether it is a known unit
 */
export function isRecipeUnit(unit: string | undefined): unit is RecipeUnit {
  return RECIPE_UNITS.some((known) => known === unit);
}

/**
 * Scales one quantity from the recipe's own servings to the reader's.
 *
 * @param quantity - the amount as written (500 for "500 g"); undefined for "to taste" or a plain item
 * @param recipeServes - how many the recipe serves as written
 * @param chosenServes - how many the reader picked
 * @returns the scaled amount, or undefined when there is nothing to scale
 */
export function scaleQuantity(
  quantity: number | undefined,
  recipeServes: number,
  chosenServes: number,
): number | undefined {
  // A row with no quantity (a "to taste" pinch, or just "salt") never scales.
  if (quantity === undefined) return undefined;
  // A recipe without a serving number can't be scaled: keep the writer's amount.
  if (recipeServes <= 0) return quantity;
  return (quantity * chosenServes) / recipeServes;
}

/**
 * How many decimals an amount keeps: none from 10 up (a cook doesn't weigh 312.5 g), one under
 * 10 (1.5 tbsp), two under 1 (0.25 tsp).
 *
 * @param quantity - the amount
 * @returns the most fraction digits to show
 */
function fractionDigitsFor(quantity: number): number {
  if (quantity >= 10) return 0;
  if (quantity >= 1) return 1;
  return 2;
}

/**
 * Writes an amount in the reader's language ("0,5" in Romanian), rounded to what a cook can
 * measure.
 *
 * @param quantity - the amount
 * @param locale - the interface language (ro or en)
 * @returns the number as text
 */
export function formatQuantity(quantity: number, locale: string): string {
  return new Intl.NumberFormat(locale, {
    maximumFractionDigits: fractionDigitsFor(quantity),
  }).format(quantity);
}

/**
 * The total time of a recipe: preparation, cooking and resting added up (board K04: "Total 45
 * min, worked out").
 *
 * @param times - the three optional times, in minutes
 * @returns the total, or undefined when none is given
 */
export function totalRecipeMinutes(times: {
  prep_minutes?: number;
  cook_minutes?: number;
  rest_minutes?: number;
}): number | undefined {
  const parts = [times.prep_minutes, times.cook_minutes, times.rest_minutes];
  const given = parts.filter((minutes): minutes is number => minutes !== undefined);
  if (given.length === 0) return undefined;
  return given.reduce((sum, minutes) => sum + minutes, 0);
}

/** A time split into days, hours and minutes, for the words "1 h 20 min". */
export interface TimeParts {
  days: number;
  hours: number;
  minutes: number;
}

/**
 * Splits minutes into days, hours and minutes, so the screen can write "1 h 20 min" or "2 days".
 *
 * @param totalMinutes - whole minutes
 * @returns the parts
 */
export function timeParts(totalMinutes: number): TimeParts {
  const whole = Math.max(0, Math.round(totalMinutes));
  const days = Math.floor(whole / 1440);
  const hours = Math.floor((whole % 1440) / 60);
  return { days, hours, minutes: whole % 60 };
}

/**
 * Keeps a servings number the reader typed or stepped to within the scaler's range.
 *
 * @param value - the number asked for
 * @returns a whole number from 1 to 99
 */
export function clampServings(value: number): number {
  if (!Number.isFinite(value)) return LOWEST_SERVINGS;
  return Math.min(HIGHEST_SERVINGS, Math.max(LOWEST_SERVINGS, Math.round(value)));
}

/** A whole number, a decimal with a point or a comma, or a fraction: "2", "1.5", "0,5", "1/2". */
const plainNumberPattern = /^\d+(?:[.,]\d+)?$/;
const fractionPattern = /^(?:(\d+)\s+)?(\d+)\/(\d+)$/;

/**
 * Reads an amount as a writer types it in the editor (board K04: "Amounts are typed as number +
 * unit"): "2", "1.5", "0,5" (the Romanian comma), "1/2" or "1 1/2".
 *
 * @param typed - the amount field's text
 * @returns the number, or undefined for an empty field or text that isn't an amount
 */
export function parseQuantity(typed: string): number | undefined {
  // Step 1: an empty field is a row with no amount ("salt", "to taste").
  const text = typed.trim();
  if (text === '') return undefined;
  // Step 2: a plain number, with a comma read as the decimal point.
  if (plainNumberPattern.test(text)) {
    const value = Number(text.replace(',', '.'));
    return value > 0 ? value : undefined;
  }
  // Step 3: a fraction, with an optional whole number in front ("1 1/2").
  const fraction = fractionPattern.exec(text);
  if (fraction === null) return undefined;
  const whole = fraction[1] === undefined ? 0 : Number(fraction[1]);
  const denominator = Number(fraction[3]);
  if (denominator === 0) return undefined;
  const value = whole + Number(fraction[2]) / denominator;
  return value > 0 ? value : undefined;
}
