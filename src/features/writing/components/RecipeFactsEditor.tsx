/**
 * RecipeFactsEditor: "Serves and times" at the top of a Recipe chapter (COOK-2a, board K04):
 * how many it serves (with an optional word such as "people"), the prep, cook and rest minutes,
 * and the total worked out from them.
 *
 * Every field is plain typed text: the amount takes "4", "1.5" or "1 1/2" (parseQuantity) and the
 * times take whole minutes. Nothing is refused while typing; once a publish is refused, the
 * fields for Serves and the time say what is missing (design books item 9).
 * Who uses it: RecipeFieldsEditor. What it calls: TextInput and RecipeTimeFields.
 */
import { TextInput } from '@/components/ui/TextInput';

import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import type { RecipeDraft } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

import { RecipeTimeFields } from './RecipeTimeFields';

/**
 * Renders the facts.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns the Serves fields, then the times (RecipeTimeFields)
 */
export function RecipeFactsEditor({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { draft, problems, isShowingProblems } = recipe;
  const isServesMissing = isShowingProblems && problems.missing.includes('serves');
  /** One typed field changed. */
  function change(field: keyof RecipeDraft, value: string) {
    recipe.update((current) => ({ ...current, [field]: value }));
  }
  return (
    <section aria-labelledby="recipe-facts-heading" className="flex flex-col gap-4">
      <h2 id="recipe-facts-heading" className="m-0 type-subheading text-ink-heading">
        {t('recipe.facts')}
      </h2>
      <div className="flex flex-wrap gap-4">
        <TextInput
          id="recipe-serves-amount"
          label={t('recipe.servesAmount')}
          value={draft.servesAmount}
          inputMode="decimal"
          maxLength={10}
          autoComplete="off"
          className="w-24"
          errorMessage={isServesMissing ? t('recipe.missing.serves') : undefined}
          onChange={(event) => change('servesAmount', event.target.value)}
        />
        <TextInput
          id="recipe-serves-unit"
          label={t('recipe.servesUnit')}
          hint={t('recipe.servesUnitHint')}
          value={draft.servesUnit}
          maxLength={40}
          autoComplete="off"
          onChange={(event) => change('servesUnit', event.target.value)}
        />
      </div>
      <RecipeTimeFields recipe={recipe} />
    </section>
  );
}
