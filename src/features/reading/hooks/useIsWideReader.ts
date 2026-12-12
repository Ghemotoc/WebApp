/**
 * useIsWideReader: whether the window is at least 1024 px wide, where the reader has room for a
 * 360 px panel column beside the text (bundle G7d2; boards B03 and B18, NEWLOOK-5b: the kit's
 * `.rgrid.two` at 1024 px and `.rgrid.open` from 1280 px).
 *
 * From 1024 px a paragraph's notes, Contents and Characters open in the right-hand column, so the
 * text keeps its place and the reader sees both at once; below that they open in the bottom sheet
 * (S1-E6-06).
 * It follows the browser's own media query, so it changes the moment the window is resized.
 * Who calls it: LazyParagraphThread and ChapterReaderPage. What it calls: window.matchMedia.
 */
import { useSyncExternalStore } from 'react';

/** At least 1024 px: Tailwind's lg breakpoint, where the reader's panel column appears. */
const WIDE_QUERY = '(min-width: 1024px)';

/**
 * Reads the media query, or null where the browser has none (unit tests, very old browsers), so
 * the thread under the paragraph is the safe default.
 *
 * @returns the query's list, or null
 */
function wideQuery(): MediaQueryList | null {
  if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') return null;
  return window.matchMedia(WIDE_QUERY);
}

/**
 * Listens for the window crossing 1024 px.
 *
 * @param onChange - React's callback to read the value again
 * @returns a function that stops listening
 */
function subscribe(onChange: () => void): () => void {
  const query = wideQuery();
  if (query === null) return () => undefined;
  query.addEventListener('change', onChange);
  return () => query.removeEventListener('change', onChange);
}

/**
 * Whether the window is at least 1024 px wide right now.
 *
 * @returns true on a wide desktop window
 */
export function useIsWideReader(): boolean {
  return useSyncExternalStore(
    subscribe,
    () => wideQuery()?.matches ?? false,
    () => false,
  );
}
