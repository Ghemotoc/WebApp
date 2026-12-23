/**
 * useRecipeFacts: a recipe's facts in words, in board order (COOK-2b, board K01): Serves, Prep,
 * Cook, Rest and Total, each only when the writer filled it in ("4 people" keeps the writer's
 * own word). Shared by the facts row on screen and the printed sheet (COOK-4b, board K07).
 * Who calls it: RecipeFactsRow and RecipePrintSheet. What it calls: useRecipeTimeWords and
 * totalRecipeMinutes().
 */
import { formatQuantity, totalRecipeMinutes } from '@/lib/recipe-amounts';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';

/** One fact: its name ("Prep") and its value ("30 min"). */
export interface RecipeFact {
  key: string;
  label: string;
  value: string;
}

/**
 * The facts the writer filled in.
 *
 * @param fields - the recipe's fields
 * @returns the facts in board order, possibly none
 */
export function useRecipeFacts(fields: RecipeFields): RecipeFact[] {
  const { t, i18n } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  const serves = fields.serves?.amount;
  const servesText =
    serves === undefined
      ? undefined
      : [formatQuantity(serves, i18n.language), fields.serves?.unit].filter(Boolean).join(' ');
  const values: Array<[string, string | undefined]> = [
    ['serves', servesText],
    ['prep', minutesText(fields.prep_minutes, timeWords)],
    ['cook', minutesText(fields.cook_minutes, timeWords)],
    ['rest', minutesText(fields.rest_minutes, timeWords)],
    ['total', minutesText(totalRecipeMinutes(fields), timeWords)],
  ];
  return values
    .filter((pair): pair is [string, string] => pair[1] !== undefined)
    .map(([key, value]) => ({ key, label: t(`facts.${key}`), value }));
}

/** A time in words, or undefined when there is none. */
function minutesText(
  minutes: number | undefined,
  timeWords: (minutes: number) => string,
): string | undefined {
  return minutes === undefined ? undefined : timeWords(minutes);
}
