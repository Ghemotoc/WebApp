/**
 * "2 minutes ago" in the page language, for "Link sent to … 2 minutes ago." (DOB-1b, board H17).
 *
 * Who calls it: components/FinishEmailStep.tsx.
 * What it calls: the browser's Intl.RelativeTimeFormat, so Romanian reads "acum 2 minute".
 */

/** Seconds in each unit, largest first. */
const units: readonly [Intl.RelativeTimeFormatUnit, number][] = [
  ['day', 86_400],
  ['hour', 3_600],
  ['minute', 60],
];

/**
 * Words for how long ago a time was.
 *
 * @param sentAt - the time, as an ISO string
 * @param now - the current time
 * @param language - the page language ('en', 'ro' and so on)
 * @returns for example "2 minutes ago", or "now" for under a minute
 */
export function sentAgo(sentAt: string, now: Date, language: string): string {
  const format = new Intl.RelativeTimeFormat(language, { numeric: 'auto' });
  const seconds = Math.max(0, Math.round((now.getTime() - new Date(sentAt).getTime()) / 1000));
  // The largest unit that fits at least once; under a minute reads as "now".
  for (const [unit, size] of units) {
    if (seconds >= size) return format.format(-Math.floor(seconds / size), unit);
  }
  return format.format(0, 'second');
}
