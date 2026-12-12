/**
 * versionMoment: when a chapter's version was kept, as History lists it (NEWLOOK-7b, board D20):
 * "Today, 14:12", "Yesterday, 21:40", "Wednesday, 18:05" within the last week, then
 * "14 October, 20:30" (and the year when it isn't this one).
 *
 * The words come from the browser's Intl (RelativeTimeFormat for today and yesterday,
 * DateTimeFormat for the weekday and date), so there are none of our own to translate; English is
 * British through dateLocaleFor (DoD: locale-aware dates). Days follow the writer's own clock.
 * Who calls it: ChapterHistoryVersions, ChapterHistoryBox, versionDescription and the editor's bar.
 * What it calls: Intl, dateLocaleFor.
 */
import { dateLocaleFor } from '@/lib/romania-time';

/** One day in milliseconds. */
const oneDay = 24 * 60 * 60 * 1000;

/**
 * How many calendar days before `now` a moment falls: 0 today, 1 yesterday.
 *
 * @returns the whole number of days (rounded, so a day with a clock change still counts as one)
 */
function daysBefore(moment: Date, now: Date): number {
  const momentDay = new Date(moment.getFullYear(), moment.getMonth(), moment.getDate()).getTime();
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  return Math.round((today - momentDay) / oneDay);
}

/**
 * The day part: today or yesterday in words, a weekday within the week, else the date.
 *
 * @returns "today", "Wednesday" or "14 October"
 */
function dayPart(moment: Date, locale: string, now: Date): string {
  const days = daysBefore(moment, now);
  if (days === 0 || days === 1) {
    return new Intl.RelativeTimeFormat(locale, { numeric: 'auto' }).format(-days, 'day');
  }
  if (days > 1 && days < 7) {
    return new Intl.DateTimeFormat(locale, { weekday: 'long' }).format(moment);
  }
  const isThisYear = moment.getFullYear() === now.getFullYear();
  return new Intl.DateTimeFormat(locale, {
    day: 'numeric',
    month: 'long',
    ...(isThisYear ? {} : { year: 'numeric' }),
  }).format(moment);
}

/**
 * Writes the day alone, for "what readers saw until today" (board D20).
 *
 * @param isoTime - the moment, as the database sends it
 * @param language - the interface language ("ro" or "en")
 * @param now - the time to count from
 * @returns "today", "yesterday", "Wednesday" or "14 October"
 */
export function versionDay(isoTime: string, language: string, now: Date = new Date()): string {
  return dayPart(new Date(isoTime), dateLocaleFor(language), now);
}

/**
 * Writes the moment a version was kept.
 *
 * @param isoTime - the moment, as the database sends it
 * @param language - the interface language ("ro" or "en")
 * @param now - the time to count from (the current time; a test passes its own)
 * @returns "Today, 14:12", "Wednesday, 18:05" or "14 October, 20:30"
 */
export function versionMoment(isoTime: string, language: string, now: Date = new Date()): string {
  const moment = new Date(isoTime);
  const locale = dateLocaleFor(language);
  const day = dayPart(moment, locale, now);
  const time = new Intl.DateTimeFormat(locale, {
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).format(moment);
  // A list row starts with a capital, in either language ("Azi", "Miercuri").
  return `${day.charAt(0).toLocaleUpperCase(locale)}${day.slice(1)}, ${time}`;
}
