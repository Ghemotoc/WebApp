/**
 * useFocusNewItem: puts the cursor in a new item's name (story S1-E17-36).
 *
 * "New character" and "New entry" make the item and open its page. The button that was pressed is
 * gone by then, so the focus fell to the top of the page and the writer had to find the name field.
 * Now the name is ready to type over.
 * Who calls it: CharactersPage and BiblePage. What it calls: the page's document.
 */
import { useEffect } from 'react';

/** Goes with the address of a new item, so only the first opening moves the focus. */
export const newItemState = { isNewItem: true } as const;

/**
 * Says whether an address was opened by making a new item.
 *
 * @param state - React Router's location.state
 * @returns true right after "New character" or "New entry"
 */
export function isNewItemState(state: unknown): boolean {
  return typeof state === 'object' && state !== null && 'isNewItem' in state;
}

/**
 * Focuses the name field once and selects its text.
 *
 * @param fieldId - the field's id
 * @param isNew - true right after the item was made
 */
export function useFocusNewItem(fieldId: string, isNew: boolean): void {
  useEffect(() => {
    if (!isNew) return;
    const field = document.getElementById(fieldId);
    if (!(field instanceof HTMLInputElement)) return;
    field.focus();
    field.select();
  }, [fieldId, isNew]);
}
