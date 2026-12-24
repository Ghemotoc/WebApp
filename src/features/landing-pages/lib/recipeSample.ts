/**
 * recipeSample: reads the recipe blocks' lines (S1-E11-99), so a public page can show the live
 * recipe parts with a sample recipe.
 *   ingredients   amount | unit | ingredient      (the unit may be empty: "2 | | onions")
 *   recipe_steps  words | minutes | start         (both optional: the step's timer, and "start" on
 *                                                  the step the cook view opens with)
 *   parts         name | words                    (what a how-to guide needs)
 * A unit from the recipe editor's list (g, kg, ml, dl, l, tsp, tbsp, cup, piece) shows in the page's
 * language; any other unit shows as typed. landing_tool_problems() checks the same formats.
 * Who calls it: TryRecipeSample, CookViewSample, GuideCardBlock and server/landing-words.ts. What
 * it calls: planLines(), partsOf() and parseQuantity().
 */
import { parseQuantity } from '../../../lib/recipe-amounts';

import { partsOf } from './atlasSample';
import { planLines } from './planBlocks';

/** One ingredient, in the shape the recipe reader takes. */
export interface SampleIngredient {
  item: string;
  quantity?: number;
  unit?: string;
}

/** One step, in the shape the recipe reader takes. */
export interface SampleStep {
  text: string;
  timer_minutes?: number;
}

/** One part of a how-to guide: "Materials", "Wood glue, a cloth". */
export interface GuidePart {
  name: string;
  words: string;
}

/**
 * Reads the ingredients. A line without an ingredient is left out.
 *
 * @param words - the field's words
 * @returns the ingredients in order
 */
export function parseSampleIngredients(words: string): SampleIngredient[] {
  return planLines(words)
    .map((line) => {
      const [amount = '', unit = '', item = ''] = partsOf(line);
      const quantity = parseQuantity(amount);
      return {
        item,
        ...(quantity !== undefined && { quantity }),
        ...(unit !== '' && { unit }),
      };
    })
    .filter((ingredient) => ingredient.item !== '');
}

/**
 * Reads the steps.
 *
 * @param words - the field's words
 * @returns the steps in order, and the place of the one marked "start" (0 when none is)
 */
export function parseSampleSteps(words: string): { steps: SampleStep[]; start: number } {
  const lines = planLines(words).map(partsOf);
  const steps = lines.map(([text = '', time = '']) => {
    const minutes = Number.parseInt(time, 10);
    return { text, ...(minutes > 0 && { timer_minutes: minutes }) };
  });
  const start = lines.findIndex((parts) => parts[2] === 'start');
  return { steps, start: Math.max(start, 0) };
}

/**
 * Reads the parts of a guide. A line without a name is left out.
 *
 * @param words - the field's words
 * @returns the parts in order
 */
export function parseGuideParts(words: string): GuidePart[] {
  return planLines(words)
    .map((line) => {
      const [name = '', about = ''] = partsOf(line);
      return { name, words: about };
    })
    .filter((part) => part.name !== '');
}
