/**
 * HowToFactsRow: the facts at the top of a How-to chapter (COOK-3b, board K02): Difficulty, Time
 * and Makes, each only when the writer gave it.
 * Who uses it: HowToChapter. What it calls: useRecipeTimeWords().
 */
import type { HowToFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { useRecipeTimeWords } from './useRecipeTimeWords';

/**
 * Renders the facts as a description list.
 *
 * @param props.fields - the guide's fields
 * @returns the facts row, or nothing when the writer gave none
 */
export function HowToFactsRow({ fields }: { fields: HowToFields }) {
  const { t } = useRecipeTranslation();
  const timeWords = useRecipeTimeWords();
  // Each fact the writer filled in, in board order; Makes keeps the writer's own words.
  const facts = [
    {
      key: 'difficulty',
      value: fields.difficulty === undefined ? undefined : t(`howTo.levels.${fields.difficulty}`),
    },
    {
      key: 'time',
      value: fields.total_minutes === undefined ? undefined : timeWords(fields.total_minutes),
    },
    { key: 'makes', value: fields.makes },
  ].filter((fact): fact is { key: string; value: string } => fact.value !== undefined);
  if (facts.length === 0) return null;
  return (
    <dl className="m-0 mb-8 flex flex-wrap gap-x-8 gap-y-4 rounded-card border border-border bg-surface px-5 py-4">
      {facts.map((fact) => (
        <div key={fact.key} className="flex flex-col gap-1">
          <dt className="type-meta text-ink-muted">{t(`howTo.facts.${fact.key}`)}</dt>
          <dd className="m-0 type-label font-semibold text-ink-heading">{fact.value}</dd>
        </div>
      ))}
    </dl>
  );
}
