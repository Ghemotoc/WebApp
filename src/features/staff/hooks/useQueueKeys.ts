/**
 * useQueueKeys: the work queue's keyboard keys (story S1-E11-46; staff redesign STAFF-5,
 * approved by Robert, 27 Nov 2026).
 *
 * J moves to the next row and K to the one before; Enter opens the row's link (the browser does
 * that by itself, because the row's link holds the focus); C claims the row; N jumps to the next
 * unclaimed row by deadline; ? opens the list of keys. A row is "current" when its link has the
 * focus, so a screen reader announces each move and Tab and the keys never disagree.
 * No key fires while someone types or inside a dialog, or with Ctrl, Cmd or Alt held (WCAG 2.1.4,
 * character key shortcuts), and none at all while the person has turned the keys off
 * (useQueueKeysSetting).
 *
 * Who calls it: a queue page (the Report queue first). The page marks each row's link with
 * queueRowMark(id) inside the element whose id it passes as listId.
 * What it calls: lib/isTypingOrInDialog.ts and the page's own onClaim, nextUnclaimedId and onHelp.
 */
import { useEffect } from 'react';

import { isTypingOrInDialog } from '../lib/isTypingOrInDialog';

/** The attribute that marks a row's way in (its link) for the keys. */
const queueRowAttribute = 'data-queue-row';

/**
 * The mark to spread on a row's link, so the keys can find and focus it.
 *
 * @param id - the row's record ID
 * @returns the props to spread on the link
 */
export function queueRowMark(id: string): { 'data-queue-row': string } {
  return { [queueRowAttribute]: id } as { 'data-queue-row': string };
}

/** What the keys need from the page. */
export interface QueueKeysOptions {
  /** The id of the element that holds the rows. */
  listId: string;
  /** False when the person turned the keys off. */
  isOn: boolean;
  /** Claims a row (C). */
  onClaim: (id: string) => void;
  /** The next unclaimed row by deadline, or null when every row is claimed (N). */
  nextUnclaimedId: () => string | null;
  /** Opens the list of keys (?). */
  onHelp: () => void;
}

/**
 * The marked row links on screen now, in list order; a hidden copy is skipped.
 *
 * @param listId - the element that holds the rows
 * @returns the links
 */
function rowLinks(listId: string): HTMLElement[] {
  const list = document.getElementById(listId);
  if (list === null) return [];
  const links = Array.from(list.querySelectorAll<HTMLElement>(`[${queueRowAttribute}]`));
  return links.filter((link) => link.getClientRects().length > 0);
}

/**
 * Moves the focus one row down (step 1) or up (step -1); from outside the list J starts at the
 * first row and K at the last.
 *
 * @param listId - the element that holds the rows
 * @param step - 1 for J, -1 for K
 */
function moveFocus(listId: string, step: 1 | -1) {
  const links = rowLinks(listId);
  if (links.length === 0) return;
  const currentIndex = links.findIndex((link) => link === document.activeElement);
  let nextIndex = step === 1 ? 0 : links.length - 1;
  if (currentIndex !== -1) nextIndex = Math.min(links.length - 1, Math.max(0, currentIndex + step));
  links[nextIndex]?.focus();
}

/**
 * Focuses the link of one row.
 *
 * @param listId - the element that holds the rows
 * @param id - the row's record ID
 */
function focusRow(listId: string, id: string) {
  rowLinks(listId)
    .find((link) => link.getAttribute(queueRowAttribute) === id)
    ?.focus();
}

/**
 * The row whose link has the focus now.
 *
 * @param listId - the element that holds the rows
 * @returns its record ID, or null when the focus is elsewhere
 */
function currentRowId(listId: string): string | null {
  const active = document.activeElement;
  if (!(active instanceof HTMLElement)) return null;
  if (document.getElementById(listId)?.contains(active) !== true) return null;
  return active.closest(`[${queueRowAttribute}]`)?.getAttribute(queueRowAttribute) ?? null;
}

/**
 * Does what one key asks.
 *
 * @param key - the key pressed
 * @param options - the page's options
 * @returns true when the key was one of the queue's and was handled
 */
function handleQueueKey(key: string, options: QueueKeysOptions): boolean {
  switch (key) {
    case 'j':
      moveFocus(options.listId, 1);
      return true;
    case 'k':
      moveFocus(options.listId, -1);
      return true;
    case 'c': {
      const id = currentRowId(options.listId);
      if (id !== null) options.onClaim(id);
      return id !== null;
    }
    case 'n': {
      const id = options.nextUnclaimedId();
      if (id !== null) focusRow(options.listId, id);
      return id !== null;
    }
    case '?':
      options.onHelp();
      return true;
    default:
      return false;
  }
}

/**
 * Listens for the queue's keys on the whole page while the queue is shown and the keys are on.
 *
 * @param options - the page's list, switch and actions
 */
export function useQueueKeys(options: QueueKeysOptions) {
  useEffect(() => {
    if (!options.isOn) return;
    /** One key press: ignored while typing, in a dialog or with a modifier held. */
    function handleKeyDown(event: KeyboardEvent) {
      if (event.defaultPrevented || event.ctrlKey || event.metaKey || event.altKey) return;
      if (isTypingOrInDialog(event.target)) return;
      if (handleQueueKey(event.key.toLowerCase(), options)) event.preventDefault();
    }
    // The listener follows the latest options: it is added again whenever they change.
    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [options]);
}
