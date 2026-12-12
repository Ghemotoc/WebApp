/**
 * Remembers, for this browser tab, that the Finish account page was already shown after this
 * log-in (DOB-1b, board H17: "Shown once per log-in, before Home").
 *
 * Who calls it: components/FinishAccountNotice.tsx (which sends the member there once) and
 * FinishAccountPage (which marks the visit).
 * What it calls: sessionStorage, which empties when the tab closes. A browser that blocks storage
 * is treated as "already shown", so nobody is sent round in a loop.
 */

/** The storage key, per member, so a second account in the same tab is asked too. */
function visitKey(userId: string): string {
  return `finish-account-shown-${userId}`;
}

/**
 * Whether the page was already shown to this member in this tab.
 *
 * @param userId - the signed-in member
 * @returns true when shown, or when storage can't be read
 */
export function wasFinishAccountShown(userId: string): boolean {
  try {
    return window.sessionStorage.getItem(visitKey(userId)) !== null;
  } catch {
    return true;
  }
}

/**
 * Marks the page as shown to this member in this tab.
 *
 * @param userId - the signed-in member
 */
export function markFinishAccountShown(userId: string): void {
  try {
    window.sessionStorage.setItem(visitKey(userId), '1');
  } catch {
    // Storage blocked: wasFinishAccountShown() already answers true, so nothing to keep.
  }
}

/**
 * The address to go on to after the page: only a path on this site, never another site.
 *
 * @param next - the ?next= value
 * @returns a path starting with one "/", or "/" for anything else
 */
export function safeNextPath(next: string | null): string {
  if (next === null || !next.startsWith('/') || next.startsWith('//')) return '/';
  return next;
}
