/**
 * reversalDateTexts: writes the moments and days of a reversed decision (story S1-E10-29).
 *
 * Who calls it: AbuseImageReversal and PoliceFirstNotice. What it calls: dateLocaleFor.
 */
import { dateLocaleFor } from '@/lib/romania-time';

/**
 * Writes a moment on the viewer's own clock, or a day without one.
 *
 * @param language - the interface language
 * @returns momentText(isoTime) and dayText("YYYY-MM-DD")
 */
export function reversalDateTexts(language: string) {
  const locale = dateLocaleFor(language);
  const moment = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' });
  // A day without a time: read it as UTC so no time zone moves it to the day before.
  const day = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeZone: 'UTC' });
  return {
    momentText: (isoTime: string | null) =>
      isoTime === null ? '' : moment.format(new Date(isoTime)),
    dayText: (isoDay: string) => day.format(new Date(isoDay)),
  };
}
