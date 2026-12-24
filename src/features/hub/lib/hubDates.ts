/**
 * The dates the Writers' hub shows: today's day in the eyebrow and how many days a contest has
 * left (bundle G9 WRITING, part a; board WritersHub: "Writers' hub · Friday 7 November" and
 * "Closes in 23 days").
 *
 * Who calls it: HomeHubCard, HubCampaignPrompt, PromptSection and the contest sections of the hub. What it calls: lib/romania-time.ts, because contests
 * open and close by the Romanian calendar (S1-E11-15); today's day is shown on the viewer's own
 * calendar (Robert, 20 Nov 2026, 18:36 UTC).
 */
import { dateLocaleFor, romaniaNowFields } from '@/lib/romania-time';

/** Milliseconds in one day, for counting days between two calendar dates. */
const dayLength = 24 * 60 * 60 * 1000;

/**
 * Writes today on the viewer's own calendar, with the weekday: "Friday 7 November" or "vineri, 7 noiembrie".
 *
 * @param now - the moment to write
 * @param language - the interface language ("ro" or "en")
 * @returns the day's text
 */
export function formatHubDay(now: Date, language: string): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  }).format(now);
}

/**
 * Writes a campaign's last day without its year: "28 February", "28 februarie" (S1-E11-104).
 *
 * @param day - the day, YYYY-MM-DD
 * @param language - the interface language
 * @returns the day's text
 */
export function formatLastDay(day: string, language: string): string {
  // The day has no time zone of its own, so it is read and written as UTC to keep it unmoved.
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    timeZone: 'UTC',
    day: 'numeric',
    month: 'long',
  }).format(new Date(`${day}T00:00:00Z`));
}

/**
 * Writes the days a prompt ran: "18 to 24 January" as each language writes a range, with the year
 * once that year is over (S1-E11-107).
 *
 * @param firstDay - the first day, YYYY-MM-DD
 * @param lastDay - the last day, YYYY-MM-DD
 * @param language - the interface language
 * @param now - today, which says whether the year needs naming
 * @returns the days' text, for example "18–24 January"
 */
export function formatDayRange(
  firstDay: string,
  lastDay: string,
  language: string,
  now: Date,
): string {
  // Step 1: a prompt of this year needs no year.
  const isThisYear = lastDay.slice(0, 4) === romaniaNowFields(now).date.slice(0, 4);
  const format = new Intl.DateTimeFormat(dateLocaleFor(language), {
    timeZone: 'UTC',
    day: 'numeric',
    month: 'long',
    ...(isThisYear ? {} : { year: 'numeric' }),
  });
  // Step 2: the days have no time zone of their own, so they are read and written as UTC.
  return format.formatRange(new Date(`${firstDay}T00:00:00Z`), new Date(`${lastDay}T00:00:00Z`));
}

/**
 * Counts the whole days from today (in Romania) to a contest's last day of entries.
 *
 * @param closesOn - the last day of entries, YYYY-MM-DD
 * @param now - the moment counted from
 * @returns 0 on the last day itself, 1 the day before, and so on; never below 0
 */
export function daysUntilClose(closesOn: string, now: Date): number {
  // Step 1: today's date on the Bucharest clock, as a YYYY-MM-DD text like closesOn.
  const today = romaniaNowFields(now).date;
  // Step 2: both dates at midnight UTC, so the difference is a whole number of days.
  const difference = Date.parse(`${closesOn}T00:00:00Z`) - Date.parse(`${today}T00:00:00Z`);
  return Math.max(0, Math.round(difference / dayLength));
}
