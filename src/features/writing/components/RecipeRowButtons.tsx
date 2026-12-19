/**
 * RecipeRowButtons: Move up, Move down and Remove beside a row of a Recipe chapter's ingredients,
 * steps or tips (COOK-2a, board K04).
 *
 * Board K04 lets the writer reorder rows; WCAG 2.2 (2.5.7) asks that dragging is never the only
 * way, so every row has the two move buttons. Each button's name says which row it acts on
 * ("Move up: Step 3"), so a screen reader user hears the same thing a sighted writer sees. At the
 * top or the bottom of the list the move that would leave it is marked unavailable but keeps its
 * place, so the focus never jumps.
 * Who uses it: IngredientRowsEditor, RecipeStepsEditor and RecipeTipsEditor.
 * What it calls: Button.
 */
import { Button } from '@/components/ui/Button';

import { useEditorTranslation } from '../registerEditorTranslations';

/** What the buttons need. */
export interface RecipeRowButtonsProps {
  /** The row's name for screen readers ("Step 3", "Ingredient 2"). */
  rowName: string;
  /** The row's place in its list, from 0. */
  index: number;
  /** How many rows the list holds. */
  count: number;
  onMove: (step: -1 | 1) => void;
  onRemove: () => void;
}

/**
 * Renders the three buttons.
 *
 * @param props - the row's name and place, and the actions
 * @returns Move up, Move down and Remove in one wrapping line
 */
export function RecipeRowButtons({
  rowName,
  index,
  count,
  onMove,
  onRemove,
}: RecipeRowButtonsProps) {
  const { t } = useEditorTranslation();
  const isFirst = index === 0;
  const isLast = index === count - 1;
  return (
    <div className="flex flex-wrap gap-2">
      <Button
        variant="secondary"
        size="small"
        aria-label={t('recipe.moveUpRow', { row: rowName })}
        aria-disabled={isFirst}
        onClick={() => (isFirst ? undefined : onMove(-1))}
      >
        {t('recipe.moveUp')}
      </Button>
      <Button
        variant="secondary"
        size="small"
        aria-label={t('recipe.moveDownRow', { row: rowName })}
        aria-disabled={isLast}
        onClick={() => (isLast ? undefined : onMove(1))}
      >
        {t('recipe.moveDown')}
      </Button>
      <Button
        variant="secondary"
        size="small"
        aria-label={t('recipe.removeRow', { row: rowName })}
        onClick={onRemove}
      >
        {t('recipe.remove')}
      </Button>
    </div>
  );
}
