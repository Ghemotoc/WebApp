/**
 * countBadgeText: the words of a small count in the top bar (design books item 16; Robert's
 * decision card "Small number, 9+ cap", 24 Nov 2026, 05:17 UTC).
 * Who uses it: InboxHeaderLink (NEWLOOK-9a; the bell and the Messages link used it before) and
 * its tests. What it calls: nothing.
 */

/**
 * The biggest number a badge spells out; anything above shows with a plus ("9+"). The one place
 * to change the cap: every count badge reads it from here (Robert, 22 Dec 2026).
 */
export const BADGE_COUNT_CAP = 9;

/**
 * The text on the badge for a count.
 *
 * @param count - how many new things there are (0 or more)
 * @returns "" for none, the number up to 9, else "9+"
 */
export function formatBadgeCount(count: number): string {
  // Step 1: nothing new, or a count that isn't a real number, draws no badge.
  if (!Number.isFinite(count) || count < 1) return '';
  // Step 2: above the cap the badge says "9+", so it stays a small circle.
  if (count > BADGE_COUNT_CAP) return `${BADGE_COUNT_CAP}+`;
  return String(Math.floor(count));
}

/** The locale keys of a badged link's name: nothing new, and a number of new things. */
export interface BadgeLinkNameKeys {
  none: string;
  some: string;
}

/**
 * The accessible name of a top-bar link that carries a count. It always says the exact number, also
 * when the badge is capped at "9+", so a screen reader never hears less than there is ("Inbox, 23
 * new"; Robert, 22 Dec 2026).
 *
 * @param t - a translation function
 * @param keys - the two locale keys; `some` is plural on {{count}}
 * @param count - how many new things there are
 * @returns the link's name
 */
export function badgeLinkName(
  t: (key: string, values?: Record<string, unknown>) => string,
  keys: BadgeLinkNameKeys,
  count: number,
): string {
  // Nothing to count draws no badge, so the link has its plain name.
  if (formatBadgeCount(count) === '') return t(keys.none);
  return t(keys.some, { count: Math.floor(count) });
}
