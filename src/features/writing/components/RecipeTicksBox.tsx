/**
 * RecipeTicksBox: "This recipe" in the editor's right column for a Recipe chapter (COOK-2a,
 * board K04): the 14 allergens under "Contains" and the three diets, as chips the writer ticks.
 *
 * Readers see only what is ticked, in words ("Contains: gluten, eggs · Vegetarian"); nothing
 * ticked shows nothing, never "free from" (COOK plan, K01). The 14 allergens are the EU's list
 * (Regulation 1169/2011, Annex II). Each chip is a toggle button with its pressed state, so a
 * screen reader hears "Gluten, toggle button, pressed".
 * Who uses it: ChapterEditorPage (EditorSettingsColumn's layout box). What it calls: Chip.
 */
import { Chip } from '@/components/ui/Chip';
import { ALLERGENS, DIETS } from '@/schemas/layoutFields';

import type { RecipeFieldsState } from '../hooks/useRecipeFields';
import type { Allergen, Diet } from '../lib/recipeDraft';
import { useEditorTranslation } from '../registerEditorTranslations';

/** A list with the key added or taken out, kept in the list's own order. */
function toggled<Key extends string>(
  keys: readonly Key[],
  all: readonly Key[],
  key: Key,
  isOn: boolean,
): Key[] {
  return all.filter((each) => (each === key ? isOn : keys.includes(each)));
}

/**
 * Renders the box.
 *
 * @param props.recipe - the recipe's state (useRecipeFields)
 * @returns "This recipe" with the allergen chips and the diet chips
 */
export function RecipeTicksBox({ recipe }: { recipe: RecipeFieldsState }) {
  const { t } = useEditorTranslation();
  const { allergens, diet } = recipe.draft;
  return (
    <section aria-labelledby="recipe-ticks-heading" className="flex flex-col gap-4">
      <h2 id="recipe-ticks-heading" className="m-0 type-subheading text-ink-heading">
        {t('recipe.thisRecipe')}
      </h2>
      <div role="group" aria-labelledby="recipe-contains-label" className="flex flex-col gap-2">
        <p id="recipe-contains-label" className="m-0 type-label text-ink">
          {t('recipe.contains')}
        </p>
        <p className="m-0 type-meta text-ink-muted">{t('recipe.containsHint')}</p>
        <div className="flex flex-wrap gap-2">
          {ALLERGENS.map((key: Allergen) => (
            <Chip
              key={key}
              isPressed={allergens.includes(key)}
              onPressedChange={(isOn) =>
                recipe.update((current) => ({
                  ...current,
                  allergens: toggled(current.allergens, ALLERGENS, key, isOn),
                }))
              }
            >
              {t(`recipe.allergens.${key}`)}
            </Chip>
          ))}
        </div>
      </div>
      <div role="group" aria-labelledby="recipe-diet-label" className="flex flex-col gap-2">
        <p id="recipe-diet-label" className="m-0 type-label text-ink">
          {t('recipe.diet')}
        </p>
        <div className="flex flex-wrap gap-2">
          {DIETS.map((key: Diet) => (
            <Chip
              key={key}
              isPressed={diet.includes(key)}
              onPressedChange={(isOn) =>
                recipe.update((current) => ({
                  ...current,
                  diet: toggled(current.diet, DIETS, key, isOn),
                }))
              }
            >
              {t(`recipe.diets.${key}`)}
            </Chip>
          ))}
        </div>
      </div>
    </section>
  );
}
