/**
 * RecipeTimeFields: the prep, cook and rest minutes of a Recipe chapter and the total worked out
 * from them (COOK-2a, board K04).
 *
 * The times take whole minutes, typed as plain text; nothing is refused while typing. Once a
 * publish is refused and neither Prep nor Cook has a time, the problem shows under Prep (design
 * books item 9).
 * Who uses it: RecipeFactsEditor. What it calls: TextInput and totalRecipeMinutes().
 */
import { TextInput } from '@/components/ui/TextInput';
import { totalRecipeMinutes } from '@/lib/recipe-amounts';

import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import { parseMinutes } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

/** The three time fields and the draft field each one fills. */
const TIME_FIELDS = [
  { key: 'prep', field: 'prepMinutes' },
  { key: 'cook', field: 'cookMinutes' },
  { key: 'rest', field: 'restMinutes' },
] as const;

/** The most digits a time takes (layout_minutes(): up to 43,200 minutes, 30 days). */
const MAXIMUM_MINUTES_LENGTH = 5;

/**
 * Renders the three times and the total.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the Prep, Cook and Rest fields and, once any has minutes, the total line
 */
export function RecipeTimeFields({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { draft, problems, isShowingProblems } = recipe;
  const isTimeMissing = isShowingProblems && problems.missing.includes('time');
  // The total adds the three times; a field that isn't a whole number counts as empty.
  const total = totalRecipeMinutes({
    prep_minutes: parseMinutes(draft.prepMinutes),
    cook_minutes: parseMinutes(draft.cookMinutes),
    rest_minutes: parseMinutes(draft.restMinutes),
  });
  return (
    <>
      <div className="flex flex-wrap gap-4">
        {TIME_FIELDS.map(({ key, field }) => (
          <TextInput
            key={key}
            id={`recipe-${key}-minutes`}
            label={t(`recipe.${key}`)}
            hint={t('recipe.minutesHint')}
            value={draft[field]}
            inputMode="numeric"
            maxLength={MAXIMUM_MINUTES_LENGTH}
            autoComplete="off"
            className="w-24"
            // The time problem sits under Prep: either Prep or Cook fills it.
            errorMessage={key === 'prep' && isTimeMissing ? t('recipe.missing.time') : undefined}
            onChange={(event) =>
              recipe.update((current) => ({ ...current, [field]: event.target.value }))
            }
          />
        ))}
      </div>
      {total !== undefined && total > 0 && (
        <p className="m-0 type-meta text-ink-muted" aria-live="polite">
          {t('recipe.total', { time: t('recipe.minutes', { count: total }) })}
        </p>
      )}
    </>
  );
}
