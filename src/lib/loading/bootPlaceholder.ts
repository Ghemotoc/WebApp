/**
 * The start-up placeholder: index.html's grey skeleton page (#boot-skeleton), shown from the first
 * paint until the app draws its frame (skeleton screens; Robert, 10 Dec 2026, 19:16 UTC).
 *
 * Why this file: index.html's own style hides the placeholder as soon as #root holds the app's
 * <div> (`#root:has(> div) ~ #boot-skeleton`). A browser without :has() would keep it under the
 * app, so the app's frames also take it out of the page once they have drawn.
 * The page's own links (S1-E5-35; server/page-links.ts) go at the same moment: they are for
 * whoever reads the page before the app draws, and the app's frame holds the real ones.
 * Who calls it: useRemoveBootPlaceholder in AppLayout (member and visitor pages) and StaffLayout.
 * What it calls: nothing but the DOM.
 */
import { useEffect } from 'react';

import { START_LINKS_ELEMENT_ID } from '../startDataFormat';

/** The id of the placeholder in index.html. */
export const BOOT_PLACEHOLDER_ID = 'boot-skeleton';

/**
 * Takes the start-up placeholder and the page's first links out, if they are still there.
 *
 * @param documentToClean - the page; the browser's own document unless a test passes another
 */
export function removeBootPlaceholder(documentToClean: Document = document): void {
  documentToClean.getElementById(BOOT_PLACEHOLDER_ID)?.remove();
  documentToClean.getElementById(START_LINKS_ELEMENT_ID)?.remove();
}

/** Removes the start-up placeholder once the calling frame has drawn. */
export function useRemoveBootPlaceholder(): void {
  useEffect(() => {
    removeBootPlaceholder();
  }, []);
}
