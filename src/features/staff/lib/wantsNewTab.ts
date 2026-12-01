/**
 * wantsNewTab: tells a plain click on a staff list's row link from a click that asks for a new tab
 * or window (story S1-E11-45, moved here for the Users list in S1-E11-47). A plain click opens the
 * row in the side panel; any other click is left to the browser, so the full page opens as an
 * ordinary link would.
 *
 * Who calls it: the Stories list's story cell and the Users lists' AccountLink. It calls nothing.
 */
import type { MouseEvent } from 'react';

/**
 * Says whether a click asks for a new tab or window (Ctrl, Cmd, Shift, Alt or not the left button).
 *
 * @param event - the click
 * @returns true when the click is not a plain left click
 */
export function wantsNewTab(event: MouseEvent): boolean {
  return event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey;
}
