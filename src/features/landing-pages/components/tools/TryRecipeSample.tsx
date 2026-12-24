/**
 * TryRecipeSample: the sample recipe's ingredients and steps (S1-E11-99). The servings buttons and
 * the sums are the recipe reader's own (RecipeServingsScaler, ingredientAmountText), so the page
 * shows what readers get. The servings a visitor picked stay while the tab is open, also when the
 * language changes; nothing is stored or sent.
 * Who shows it: TryRecipeBlock, as a lazy chunk. What it calls: those two, the recipe texts,
 * parseSampleIngredients, parseSampleSteps and useTriedValue.
 */
import { useId } from 'react';

import { ingredientAmountText, type AmountWords } from '@/features/reading/recipe/recipeReading';
import { RecipeServingsScaler } from '@/features/reading/recipe/RecipeServingsScaler';
import { useRecipeTranslation } from '@/features/reading/registerRecipeTranslations';
import { clampServings } from '@/lib/recipe-amounts';

import { useTriedValue } from '../../hooks/useTriedValue';
import {
  parseSampleIngredients,
  parseSampleSteps,
  type SampleIngredient,
} from '../../lib/recipeSample';

/** The ingredients at the chosen servings, a fine line between them. */
function SampleIngredients(props: { rows: SampleIngredient[]; words: AmountWords; label: string }) {
  return (
    <ul aria-label={props.label} className="m-0 list-none divide-y divide-hairline p-0">
      {props.rows.map((row, place) => (
        <li key={place} className="flex gap-4 py-3 type-body text-ink">
          <span className="min-w-20 shrink-0 font-semibold text-ink-heading">
            {ingredientAmountText(row, props.words)}
          </span>
          <span className="min-w-0">{row.item}</span>
        </li>
      ))}
    </ul>
  );
}

/** What the sample needs: the block's id, the same in both languages, and its fields' words. */
interface TryRecipeSampleProps {
  sampleKey: string;
  serves: string;
  ingredients: string;
  steps: string;
}

/**
 * Renders both sides.
 *
 * @returns the servings with the ingredients, then the steps
 */
export default function TryRecipeSample(props: TryRecipeSampleProps) {
  const { t, i18n } = useRecipeTranslation();
  const stepsId = useId();
  const recipeServes = clampServings(Number(props.serves));
  const [chosen, setChosen] = useTriedValue(`${props.sampleKey}-serves`, String(recipeServes));
  const chosenServes = Number(chosen);
  const words: AmountWords = {
    recipeServes,
    chosenServes,
    locale: i18n.language,
    unitWord: (unit) => t(`units.${unit}`),
  };
  return (
    <>
      {/* Step 1: the servings and what they need. */}
      <div className="flex min-w-0 flex-col gap-2">
        <RecipeServingsScaler
          recipeServes={recipeServes}
          chosenServes={chosenServes}
          onChange={(servings) => setChosen(String(servings))}
        />
        <SampleIngredients
          rows={parseSampleIngredients(props.ingredients)}
          words={words}
          label={t('ingredients.heading')}
        />
      </div>
      {/* Step 2: the steps, which stay the same. */}
      <div className="min-w-0">
        <h3 id={stepsId} className="m-0 type-subheading text-ink-heading">
          {t('steps.heading')}
        </h3>
        <ol aria-labelledby={stepsId} className="m-0 list-none divide-y divide-hairline p-0">
          {parseSampleSteps(props.steps).steps.map((step, place) => (
            <li key={place} className="flex gap-4 py-3 type-body text-ink">
              <span aria-hidden="true" className="min-w-5 type-subheading text-ink-heading">
                {place + 1}
              </span>
              <span className="min-w-0">{step.text}</span>
            </li>
          ))}
        </ol>
      </div>
    </>
  );
}
