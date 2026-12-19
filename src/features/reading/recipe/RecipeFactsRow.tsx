/**
 * RecipeFactsRow: the facts at the top of a Recipe chapter (COOK-2b, board K01): Serves, Prep,
 * Cook, Rest and Total, each only when the writer gave it. Total is worked out from the times.
 * Who uses it: RecipeChapter. What it calls: totalRecipeMinutes() and useRecipeTimeWords().
 */
import { formatQuantity, totalRecipeMinutes } from '@/lib/recipe-amounts';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';

/**
 * Renders the facts as a description list.
 *
 * @param props.fields - the recipe's fields
 * @returns the facts row, or nothing when the writer gave none
 */
export function RecipeFactsRow({ fields }: { fields: RecipeFields }) {
  const { t, i18n } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  // Each fact the writer filled in, in board order; "4 people" keeps the writer's own word.
  const serves = fields.serves?.amount;
  const servesText =
    serves === undefined
      ? undefined
      : [formatQuantity(serves, i18n.language), fields.serves?.unit].filter(Boolean).join(' ');
  const total = totalRecipeMinutes(fields);
  const facts = [
    { key: 'serves', value: servesText },
    { key: 'prep', value: minutesText(fields.prep_minutes, timeWords) },
    { key: 'cook', value: minutesText(fields.cook_minutes, timeWords) },
    { key: 'rest', value: minutesText(fields.rest_minutes, timeWords) },
    { key: 'total', value: minutesText(total, timeWords) },
  ].filter((fact): fact is { key: string; value: string } => fact.value !== undefined);
  if (facts.length === 0) return null;
  return (
    <dl className="m-0 mb-8 flex flex-wrap gap-x-8 gap-y-4 rounded-card border border-border bg-surface px-5 py-4">
      {facts.map((fact) => (
        <div key={fact.key} className="flex flex-col gap-1">
          <dt className="type-meta text-ink-muted">{t(`facts.${fact.key}`)}</dt>
          <dd className="m-0 type-label font-semibold text-ink-heading">{fact.value}</dd>
        </div>
      ))}
    </dl>
  );
}

/** A time in words, or undefined when there is none. */
function minutesText(
  minutes: number | undefined,
  timeWords: (minutes: number) => string,
): string | undefined {
  return minutes === undefined ? undefined : timeWords(minutes);
}
