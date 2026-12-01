/**
 * The time words on the Today page (story S1-E11-44): how long until an item is due, how long
 * it has waited, and how long a removal order has left.
 *
 * Who calls it: components/today/TodayRow.tsx and RemovalOrderNotice.tsx. What it calls next:
 * nothing but the browser's Intl.RelativeTimeFormat, so Romanian and English read naturally.
 */

/** The steps a relative time is rounded to, largest first, in seconds. */
const timeSteps: { unit: Intl.RelativeTimeFormatUnit; seconds: number }[] = [
  { unit: 'day', seconds: 86_400 },
  { unit: 'hour', seconds: 3_600 },
  { unit: 'minute', seconds: 60 },
];

/**
 * Says a moment relative to now, in the largest whole unit that fits ("in 3 hours", "2 days ago").
 *
 * @param moment - the moment to describe
 * @param now - the current time
 * @param locale - the BCP 47 locale to write in, for example "ro" or "en-GB"
 * @returns the relative time; under a minute reads as "now"
 */
export function relativeTime(moment: Date, now: Date, locale: string): string {
  const format = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' });
  const differenceSeconds = (moment.getTime() - now.getTime()) / 1000;
  // Step 1: pick the largest unit with at least one whole step in it.
  for (const step of timeSteps) {
    if (Math.abs(differenceSeconds) >= step.seconds) {
      return format.format(Math.trunc(differenceSeconds / step.seconds), step.unit);
    }
  }
  // Step 2: under a minute either way is "now".
  return format.format(0, 'second');
}

/**
 * Tells whether a deadline has passed.
 *
 * @param deadline - the deadline, or null for an item without one
 * @param now - the current time
 * @returns true only for a deadline in the past
 */
export function isOverdue(deadline: Date | null, now: Date): boolean {
  return deadline !== null && deadline.getTime() < now.getTime();
}
