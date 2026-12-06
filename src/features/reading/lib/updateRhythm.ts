/**
 * updateRhythm: the weekday a story's chapters usually come out on, for "Updates: Fridays" on the
 * story page (NEWLOOK-5a, board B01's at-a-glance list).
 *
 * Worked out from the chapters' own publishing dates, so it needs nothing new from the database:
 * when at least three of the last four published chapters came out on the same weekday (Romanian
 * time, the platform's calendar, CALM-8b), that weekday is the rhythm. Otherwise there is none and
 * the page says when the last chapter came out instead.
 * Who calls it: StoryAtGlance. What it calls: Intl.DateTimeFormat with a fixed English locale, only
 * to read the weekday number, never to show text.
 */
import { ROMANIA_TIME_ZONE } from '@/lib/romania-time';

/** How many recent chapters are looked at. */
const CHAPTERS_LOOKED_AT = 4;

/** How many of them must share a weekday for it to count as a rhythm. */
const CHAPTERS_ON_THE_DAY = 3;

/** The weekday names the formatter gives, in the order 0 = Sunday … 6 = Saturday. */
const weekdayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/** Reads the weekday in Romanian time; the locale is fixed because only the name's position matters. */
const weekdayReader = new Intl.DateTimeFormat('en-GB', {
  weekday: 'short',
  timeZone: ROMANIA_TIME_ZONE,
});

/**
 * The weekday a moment falls on in Romania.
 *
 * @param instant - an ISO date and time
 * @returns 0 (Sunday) to 6 (Saturday)
 */
function romanianWeekday(instant: string): number {
  return weekdayNames.indexOf(weekdayReader.format(new Date(instant)));
}

/**
 * The story's weekday, if it has one.
 *
 * @param publishedDates - the published chapters' dates, any order
 * @returns 0 (Sunday) to 6 (Saturday), or null when there is no clear rhythm
 */
export function updateWeekday(publishedDates: string[]): number | null {
  // Step 1: the latest few chapters only, newest first.
  const recent = [...publishedDates].sort().reverse().slice(0, CHAPTERS_LOOKED_AT);
  if (recent.length < CHAPTERS_ON_THE_DAY) return null;
  // Step 2: count each weekday and keep the one with enough chapters on it.
  const counts = new Map<number, number>();
  for (const date of recent) {
    const weekday = romanianWeekday(date);
    counts.set(weekday, (counts.get(weekday) ?? 0) + 1);
  }
  for (const [weekday, count] of counts) {
    if (count >= CHAPTERS_ON_THE_DAY) return weekday;
  }
  return null;
}
