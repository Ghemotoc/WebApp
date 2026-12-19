/**
 * RecipeFactsRow: the facts at the top of a Recipe chapter (COOK-2b, board K01): Serves, Prep,
 * Cook, Rest and Total, each only when the writer gave it. Total is worked out from the times.
 * Who uses it: RecipeChapter. What it calls: useRecipeFacts().
 */
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeFacts } from './useRecipeFacts';

/**
 * Renders the facts as a description list.
 *
 * @param props.fields - the recipe's fields
 * @returns the facts row, or nothing when the writer gave none
 */
export function RecipeFactsRow({ fields }: { fields: RecipeFields }) {
  const facts = useRecipeFacts(fields);
  if (facts.length === 0) return null;
  return (
    <dl className="m-0 mb-8 flex flex-wrap gap-x-8 gap-y-4 rounded-card border border-border bg-surface px-5 py-4">
      {facts.map((fact) => (
        <div key={fact.key} className="flex flex-col gap-1">
          <dt className="type-meta text-ink-muted">{fact.label}</dt>
          <dd className="m-0 type-label font-semibold text-ink-heading">{fact.value}</dd>
        </div>
      ))}
    </dl>
  );
}
