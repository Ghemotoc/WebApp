/**
 * useRecipeTimeWords: writes minutes the way the recipe reader shows them ("45 min", "1 h 20 min",
 * "2 d 3 h") in the reader's interface language (COOK-2b, board K01).
 * Who calls it: RecipeFactsRow and RecipeStepTimer. What it calls: timeParts().
 */
import { timeParts } from '@/lib/recipe-amounts';

import { useRecipeTranslation } from '../registerRecipeTranslations';

/**
 * The function that turns minutes into words.
 *
 * @returns (minutes) => "1 h 20 min"
 */
export function useRecipeTimeWords(): (minutes: number) => string {
  const { t } = useRecipeTranslation();
  return (minutes) => {
    const parts = timeParts(minutes);
    // Only the parts that aren't zero, largest first; zero minutes still reads "0 min".
    const words = [
      parts.days > 0 ? t('time.days', { count: parts.days }) : '',
      parts.hours > 0 ? t('time.hours', { count: parts.hours }) : '',
      parts.minutes > 0 ? t('time.minutes', { count: parts.minutes }) : '',
    ].filter((word) => word !== '');
    return words.length === 0 ? t('time.minutes', { count: 0 }) : words.join(' ');
  };
}
