/**
 * shortAgo: how long ago something happened, in the Inbox's short words: "2 min", "3 hr",
 * "1 day", "2 wk" (NEWLOOK-9a; board E11's "· message · 2 min").
 *
 * It uses the browser's own unit names (Intl.NumberFormat with the short unit style), so Romanian
 * and English both read naturally without new words in the locale files.
 * Who calls it: the Inbox rows. What it calls: nothing.
 */

/** The steps, largest first: a time is told in the largest unit it has reached. */
const units: Array<[Intl.NumberFormatOptions['unit'], number]> = [
  ['year', 365 * 24 * 3600],
  ['week', 7 * 24 * 3600],
  ['day', 24 * 3600],
  ['hour', 3600],
  ['minute', 60],
];

/**
 * Says how long ago a time was.
 *
 * @param isoDate - the time, as an ISO date
 * @param language - the interface language ("ro" or "en")
 * @param now - the moment to count from (tests pass a fixed one)
 * @returns for example "2 min" or "3 days"; under a minute, "1 min"
 */
export function shortAgo(isoDate: string, language: string, now: Date = new Date()): string {
  const secondsAgo = Math.max(0, Math.round((now.getTime() - new Date(isoDate).getTime()) / 1000));
  // Step 1: the largest unit the time has reached, rounded down ("3 days", not "3.6").
  for (const [unit, seconds] of units) {
    if (secondsAgo >= seconds) {
      return new Intl.NumberFormat(language, { style: 'unit', unit, unitDisplay: 'short' }).format(
        Math.floor(secondsAgo / seconds),
      );
    }
  }
  // Step 2: under a minute reads as one minute, so the line never says "0".
  return new Intl.NumberFormat(language, {
    style: 'unit',
    unit: 'minute',
    unitDisplay: 'short',
  }).format(1);
}
