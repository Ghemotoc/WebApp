/**
 * RecipeIngredients: the Ingredients section of a Recipe chapter (COOK-2b, board K01): the
 * servings scaler beside the heading, group headings, and each ingredient with a tick button, its
 * amount at the chosen servings and its words. Under the list: "Ticks stay on this device." and
 * Clear ticks.
 * Who uses it: RecipeChapter. What it calls: RecipeServingsScaler, useRecipeTicks and
 * ingredientAmountText().
 */
import { Button } from '@/components/ui/Button';
import { CheckIcon } from '@/components/icons/CheckIcon';
import { cn } from '@/lib/utils';
import type { RecipeFields } from '@/schemas/layoutFields';

import { useRecipeTranslation } from '../registerRecipeTranslations';

import { ingredientAmountText, type AmountWords, type IngredientAmountRow } from './recipeReading';
import { RecipeServingsScaler } from './RecipeServingsScaler';
import { useRecipeTicks, type RecipeTicks } from './useRecipeTicks';

/** What the section needs. */
export interface RecipeIngredientsProps {
  chapterId: string;
  fields: RecipeFields;
  recipeServes: number;
  chosenServes: number;
  onServesChange: (servings: number) => void;
}

/** What one ingredient row needs. */
interface IngredientLineProps {
  row: IngredientAmountRow;
  place: number;
  ticks: RecipeTicks;
  words: AmountWords;
}

/** One ingredient: the tick, the amount, the words and the writer's note. */
function IngredientLine({ row, place, ticks, words }: IngredientLineProps) {
  const { t } = useRecipeTranslation();
  const isTicked = ticks.isTicked(place);
  const amount = ingredientAmountText(row, words);
  const name = [row.item, row.note].filter(Boolean).join(', ');
  return (
    <li className={cn('flex items-start gap-3 py-2', isTicked && 'text-ink-muted')}>
      <button
        type="button"
        aria-pressed={isTicked}
        aria-label={t('ingredients.gotIt', { item: [amount, name].filter(Boolean).join(' ') })}
        onClick={() => ticks.toggle(place)}
        className="flex size-6 shrink-0 items-center justify-center rounded-field border border-control-border bg-surface aria-pressed:border-chip-on aria-pressed:bg-chip-on aria-pressed:text-chip-on-text"
      >
        {isTicked && <CheckIcon size={14} aria-hidden="true" />}
      </button>
      <span className="min-w-20 font-semibold">{amount}</span>
      <span className={cn(isTicked && 'line-through')}>{name}</span>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @returns the heading with the scaler, the grouped list and the ticks line
 */
export function RecipeIngredients(props: RecipeIngredientsProps) {
  const { chapterId, fields, recipeServes, chosenServes, onServesChange } = props;
  const { t, i18n } = useRecipeTranslation();
  const ticks = useRecipeTicks(chapterId);
  const words: AmountWords = {
    recipeServes,
    chosenServes,
    locale: i18n.language,
    unitWord: (unit) => t(`units.${unit}`),
  };
  return (
    <section aria-labelledby="recipe-ingredients" className="mb-8 flex flex-col gap-3">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h2 id="recipe-ingredients" className="m-0 type-heading text-ink-heading">
          {t('ingredients.heading')}
        </h2>
        {recipeServes > 0 && (
          <RecipeServingsScaler
            recipeServes={recipeServes}
            chosenServes={chosenServes}
            onChange={onServesChange}
          />
        )}
      </div>
      <ul className="m-0 list-none p-0">
        {fields.ingredients.map((row, place) =>
          'heading' in row ? (
            <li key={place} className="pt-4 pb-1">
              <h3 className="m-0 type-subheading text-ink-heading">{row.heading}</h3>
            </li>
          ) : (
            <IngredientLine key={place} row={row} place={place} ticks={ticks} words={words} />
          ),
        )}
      </ul>
      <p className="m-0 flex flex-wrap items-center gap-3 type-meta text-ink-muted">
        {t('ingredients.ticksLine')}
        {ticks.hasTicks && (
          <Button variant="text" size="small" onClick={ticks.clear}>
            {t('ingredients.clearTicks')}
          </Button>
        )}
      </p>
    </section>
  );
}
