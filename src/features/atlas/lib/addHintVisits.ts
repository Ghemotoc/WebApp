/**
 * addHintVisits: whether At a glance's "First steps" card (New character, Add a relationship)
 * still shows (user stories bundle 6, story 6.2: "The hints 'New character' and 'Add a
 * relationship' show for the first 3 visits, then fold away"; until NEWLOOK-8a the hints were the
 * top bar's two buttons, which folded to their icons).
 *
 * A visit is one browser session that opens At a glance: the first time it opens in a session adds
 * one to a count kept on this device, and the other pages of the same session add nothing. After
 * three visits the card folds away.
 * A per-device convenience only: the browser's storage can be empty, blocked or throw, so every
 * read and write is guarded, and without storage the words always show.
 * Who calls it: components/FirstStepsCard.tsx. What it calls: localStorage and sessionStorage.
 */

/** The storage key of the number of visits on this device. */
const visitCountKey = 'tmc-atlas-visits';

/** The session flag that says this session's visit is already counted. */
const countedThisSessionKey = 'tmc-atlas-visit-counted';

/** How many visits show the words (story 6.2). */
export const visitsWithHints = 3;

/**
 * Counts this session's visit once, and says how many visits there have been.
 *
 * @returns the number of visits, this one included; 0 when the browser keeps no storage
 */
export function countAtlasVisit(): number {
  try {
    const stored = Number(window.localStorage.getItem(visitCountKey) ?? '0');
    const visits = Number.isFinite(stored) ? stored : 0;
    // Step 1: a page later in the same session doesn't count again.
    if (window.sessionStorage.getItem(countedThisSessionKey) !== null) return visits;
    // Step 2: the session's first Atlas page counts one visit.
    window.sessionStorage.setItem(countedThisSessionKey, '1');
    window.localStorage.setItem(visitCountKey, String(visits + 1));
    return visits + 1;
  } catch {
    // Storage is off or full: the words keep showing, which is the safe side.
    return 0;
  }
}

/**
 * Whether the words still show.
 *
 * @param visits - the visits so far, from countAtlasVisit()
 * @returns true for the first three visits (and when storage is off)
 */
export function showsAddHints(visits: number): boolean {
  return visits <= visitsWithHints;
}
