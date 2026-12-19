/**
 * useFocusAfterAdd: puts the focus in a row the writer just added to a Recipe chapter's
 * ingredients, steps or tips (COOK-2a, board K04).
 *
 * After "Add step" the new row's field takes the focus, so a keyboard or screen reader user can
 * type straight away instead of hunting for it (WCAG 2.2, 2.4.3 focus order). The field only
 * exists after React draws the new row, so the id waits until the next drawing.
 * Who calls it: IngredientRowsEditor, RecipeStepsEditor and RecipeTipsEditor.
 * What it calls: nothing outside React and the page itself.
 */
import { useEffect, useState } from 'react';

/**
 * Gives a function that focuses a field by id once it has been drawn.
 *
 * @returns focusSoon(id): call it with the new row's field id right after adding the row
 */
export function useFocusAfterAdd(): (fieldId: string) => void {
  const [waitingId, setWaitingId] = useState<string | null>(null);
  useEffect(() => {
    if (waitingId === null) return;
    // The row is drawn by now: focus its field, then forget the id.
    document.getElementById(waitingId)?.focus();
    setWaitingId(null);
  }, [waitingId]);
  return setWaitingId;
}
