/**
 * useIsPhoneWidth: whether the window is narrower than 600 px, where a landing page's cards and
 * rows fold so a phone shows the whole page in a few swipes (S1-E20-22; Sasha's notes, 1 Jan 2027).
 *
 * It follows the browser's own media query, so it changes the moment a phone is turned.
 * Who calls it: IconCardsBlock and FactsTableBlock. What it calls: window.matchMedia.
 */
import { useSyncExternalStore } from 'react';

/** Narrower than 600 px. */
const phoneQuery = '(max-width: 599.98px)';

/**
 * The media query, or null where the browser has none (tests, very old browsers), so the page with
 * every word open is the safe default.
 *
 * @returns the query's list, or null
 */
function phoneWidthQuery(): MediaQueryList | null {
  if (typeof window.matchMedia !== 'function') return null;
  return window.matchMedia(phoneQuery);
}

/**
 * Listens for the window crossing 600 px.
 *
 * @param onChange - React's callback to read the value again
 * @returns a function that stops listening
 */
function subscribe(onChange: () => void): () => void {
  const query = phoneWidthQuery();
  if (query === null) return () => undefined;
  query.addEventListener('change', onChange);
  return () => query.removeEventListener('change', onChange);
}

/**
 * Whether the window has a phone's width right now.
 *
 * @returns true under 600 px
 */
export function useIsPhoneWidth(): boolean {
  return useSyncExternalStore(
    subscribe,
    () => phoneWidthQuery()?.matches ?? false,
    () => false,
  );
}
