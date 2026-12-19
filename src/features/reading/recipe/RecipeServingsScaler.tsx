/**
 * RecipeServingsScaler: Fewer and More beside the number of servings (COOK-2b, board K01). Every
 * amount in the ingredients follows the number; away from the recipe's own number it shows
 * "Recipe serves 4" and Reset. The new number is announced to screen readers.
 * Who uses it: RecipeIngredients. What it calls: clampServings() and the Button.
 */
import { Button } from '@/components/ui/Button';
import { ActionIcon } from '@/components/icons/ActionIcon';
import { clampServings, HIGHEST_SERVINGS, LOWEST_SERVINGS } from '@/lib/recipe-amounts';

import { useRecipeTranslation } from '../registerRecipeTranslations';

/** What the scaler needs. */
export interface RecipeServingsScalerProps {
  /** How many the recipe serves as written. */
  recipeServes: number;
  /** How many the reader picked. */
  chosenServes: number;
  onChange: (servings: number) => void;
}

/**
 * Renders the scaler.
 *
 * @returns Fewer, the number, More and, when scaled, the recipe's own number and Reset
 */
export function RecipeServingsScaler(props: RecipeServingsScalerProps) {
  const { recipeServes, chosenServes, onChange } = props;
  const { t } = useRecipeTranslation();
  const isScaled = chosenServes !== recipeServes;
  /** One step up or down, kept from 1 to 99. */
  function step(by: -1 | 1) {
    onChange(clampServings(chosenServes + by));
  }
  return (
    <div
      role="group"
      aria-label={t('servings.label')}
      className="flex flex-wrap items-center gap-3"
    >
      <span className="type-meta text-ink-muted">{t('servings.label')}</span>
      <Button
        variant="secondary"
        size="small"
        aria-label={t('servings.fewer')}
        aria-disabled={chosenServes <= LOWEST_SERVINGS}
        onClick={() => step(-1)}
      >
        <ActionIcon name="minus" size={18} aria-hidden="true" />
      </Button>
      <b className="min-w-6 text-center type-label text-ink-heading" aria-live="polite">
        <span className="sr-only">{t('servings.now', { count: chosenServes })}</span>
        <span aria-hidden="true">{chosenServes}</span>
      </b>
      <Button
        variant="secondary"
        size="small"
        aria-label={t('servings.more')}
        aria-disabled={chosenServes >= HIGHEST_SERVINGS}
        onClick={() => step(1)}
      >
        <ActionIcon name="plus" size={18} aria-hidden="true" />
      </Button>
      {isScaled && (
        <>
          <span className="type-meta text-ink-muted">
            {t('servings.recipeServes', { count: recipeServes })}
          </span>
          <Button variant="text" size="small" onClick={() => onChange(recipeServes)}>
            {t('servings.reset')}
          </Button>
        </>
      )}
    </div>
  );
}
