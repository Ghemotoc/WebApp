/**
 * selectionBarSlot: the place inside the floating bar over a mouse selection where other features
 * put their buttons (NEWLOOK-5b, board B12: "Add a note" and "Quote card" in one bar).
 *
 * Why: the bar belongs to the reader's comments (SelectionComment, fetched on the first
 * selection), and the quote buttons to sharing (QuoteShareBar, fetched on its own). Each stays in
 * its own file for the reader's script budget, so the bar names an empty element here while it is
 * drawn, and QuoteShareBar draws its buttons into it (a React portal). With no bar (comments off or
 * paused, or a touch screen) the slot is null and QuoteShareBar keeps its own bar at the foot.
 * Who uses it: SelectionComment sets it; QuoteShareBar reads it with useSelectionBarSlot.
 */
import { useSyncExternalStore } from 'react';

/** The element inside the bar, or null while no bar is drawn. */
let currentSlot: HTMLElement | null = null;
/** Whoever is waiting to hear that the slot changed. */
const listeners = new Set<() => void>();

/**
 * Names the bar's slot, or null when the bar goes. React calls it as a ref callback.
 *
 * @param element - the slot element, or null
 */
export function setSelectionBarSlot(element: HTMLElement | null): void {
  if (currentSlot === element) return;
  currentSlot = element;
  for (const listener of listeners) listener();
}

/**
 * Listens for the slot to change (useSyncExternalStore's subscribe).
 *
 * @param listener - called on each change
 * @returns the function that stops listening
 */
function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

/**
 * The bar's slot as it is now, redrawing the caller when it changes.
 *
 * @returns the slot element, or null while no bar is drawn
 */
export function useSelectionBarSlot(): HTMLElement | null {
  return useSyncExternalStore(
    subscribe,
    () => currentSlot,
    () => null,
  );
}
