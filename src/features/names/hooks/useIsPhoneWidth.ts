/**
 * useIsPhoneWidth: whether the window is narrower than 600 px, where the names' pages fold their
 * long parts into rows that open (the approved drawing of 31 Dec 2026).
 *
 * Who calls it: PhoneFold. What it calls: window.matchMedia, so a turned phone changes at once.
 */
import { useSyncExternalStore } from 'react';

/** Narrower than 600 px. */
const phoneQuery = '(max-width: 599.98px)';

/**
 * Reads the media query, or null where the browser has none (tests, very old browsers).
 *
 * @returns the query's list, or null
 */
function phoneMedia(): MediaQueryList | null {
  return typeof window.matchMedia === 'function' ? window.matchMedia(phoneQuery) : null;
}

/**
 * Listens for the window crossing 600 px.
 *
 * @param onChange - React's callback to read the value again
 * @returns a function that stops listening
 */
function subscribe(onChange: () => void): () => void {
  const media = phoneMedia();
  media?.addEventListener('change', onChange);
  return () => media?.removeEventListener('change', onChange);
}

/**
 * Whether the window is as narrow as a phone right now.
 *
 * @returns true under 600 px
 */
export function useIsPhoneWidth(): boolean {
  return useSyncExternalStore(
    subscribe,
    () => phoneMedia()?.matches ?? false,
    () => false,
  );
}
