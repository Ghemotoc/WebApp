/**
 * useHintTurn: one hint on screen at a time (the brief's rule 2: if two qualify, the one higher
 * on the page shows; the other waits for the next visit).
 *
 * Each hint that wants to show signs up with the element it sits in; the one first in the page's
 * order wins. A hint that loses stays hidden for the rest of the visit, so a hint never jumps in
 * when the winner leaves.
 * Who calls it: MemberHint.
 */
import { useEffect, useState, useSyncExternalStore } from 'react';

/** The hints that want to show now, each with the element it sits in. */
const waiting = new Map<string, HTMLElement>();

/** The hint showing now, once one has won; it keeps the turn while it stays on the page. */
let winner: string | null = null;

/** The hints that lost a turn this visit; they wait for the next visit. */
const lostThisVisit = new Set<string>();

/** Who to tell when the winner changes. */
const listeners = new Set<() => void>();

/**
 * Finds the hint whose place comes first in the page's order.
 *
 * @returns the first hint's key, or null when none waits
 */
function firstInPage(): string | null {
  let first: { key: string; element: HTMLElement } | null = null;
  for (const [key, element] of waiting) {
    // A hint that lost its turn earlier in the visit waits for the next visit.
    if (lostThisVisit.has(key)) continue;
    // DOCUMENT_POSITION_PRECEDING: this element comes before the first one so far.
    const comesFirst =
      first === null ||
      (first.element.compareDocumentPosition(element) & Node.DOCUMENT_POSITION_PRECEDING) !== 0;
    if (comesFirst) first = { key, element };
  }
  return first === null ? null : first.key;
}

/**
 * Picks the winner among the hints waiting, unless the one showing is still on the page; every
 * other hint waiting loses its turn for this visit.
 */
function pickWinner() {
  if (winner !== null && waiting.has(winner)) return;
  winner = firstInPage();
  for (const key of waiting.keys()) if (key !== winner) lostThisVisit.add(key);
  for (const listener of listeners) listener();
}

/**
 * Follows the winner for useSyncExternalStore.
 *
 * @param listener - called when the winner changes
 * @returns the way to stop listening
 */
function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => listeners.delete(listener);
}

/**
 * Asks for the turn while wantsTurn is true.
 *
 * @param key - the hint's key
 * @param element - the element the hint sits in (its place on the page)
 * @param wantsTurn - true while the hint's own rules let it show
 * @returns true while this hint is the one on screen
 */
export function useHintTurn(key: string, element: HTMLElement | null, wantsTurn: boolean): boolean {
  const [hasLost] = useState(() => lostThisVisit.has(key));
  useEffect(() => {
    if (!wantsTurn || element === null || hasLost) return undefined;
    waiting.set(key, element);
    // A short wait lets every hint on a new page sign up before one is picked.
    const pickSoon = window.setTimeout(pickWinner, 0);
    return () => {
      window.clearTimeout(pickSoon);
      waiting.delete(key);
      if (winner === key) winner = null;
    };
  }, [key, element, wantsTurn, hasLost]);
  const current = useSyncExternalStore(subscribe, () => winner);
  return wantsTurn && !hasLost && current === key;
}

/**
 * Forgets every turn (between unit tests only).
 */
export function resetHintTurnsForTests() {
  waiting.clear();
  lostThisVisit.clear();
  winner = null;
}
