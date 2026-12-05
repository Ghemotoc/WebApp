/**
 * WeekStrip: the seven days of the writing week, Monday to Sunday (NEWLOOK-3c; boards A01 "This
 * week" and A03 "Writing days", kit .wk).
 *
 * A day with new words is filled with a tick, today is ringed, and while a member from 18 keeps a
 * running streak a missed day before today is drawn dashed as a rest day. Each day is a list item
 * named in full for screen readers in hidden text ("Monday, wrote"); the letters on screen come from the
 * calendar of the interface language (M T W … in English, L M M … in Romanian).
 * Who shows it: HubWritingDays and HomeWritingWeek. What it calls: writingDayState.
 */
import { dateLocaleFor } from '@/lib/romania-time';

import { writingDayState, type WritingDays, type WritingDayState } from '../api/writingDays';
import { useHubTranslation } from '../registerHubTranslations';

/** The class each state adds to its day (src/styles/index.css, .tmc-week-strip). */
const stateClass: Record<WritingDayState, string> = {
  wrote: 'tmc-week-strip__wrote',
  today: 'tmc-week-strip__today',
  rest: 'tmc-week-strip__rest',
  plain: '',
};

/**
 * Writes a day's weekday, long ("Monday") or as one letter ("M").
 *
 * @param day - YYYY-MM-DD
 * @param language - the interface language
 * @param width - long or narrow
 * @returns the weekday
 */
function weekdayOf(day: string, language: string, width: 'long' | 'narrow'): string {
  // Noon UTC keeps the date on the same day in every time zone the browser may be in.
  const moment = new Date(`${day}T12:00:00Z`);
  return new Intl.DateTimeFormat(dateLocaleFor(language), { weekday: width, timeZone: 'UTC' })
    .format(moment)
    .replace(/^./, (letter) => letter.toUpperCase());
}

/** The tick drawn in a day with words (the kit's 14 px check). */
function Tick() {
  return (
    <svg
      width="14"
      height="14"
      viewBox="0 0 24 24"
      aria-hidden="true"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <path d="m5 12 5 5 9-10" />
    </svg>
  );
}

/**
 * Renders the strip.
 *
 * @returns the list of seven days
 */
export function WeekStrip({ days }: { days: WritingDays }) {
  const { t, i18n } = useHubTranslation();
  return (
    // Exempt from the look check: boards A01 and A03 draw the strip with a 6 px gap, 10 px
    // corners and 2 px between letter and tick (kit .wk), outside the spacing and corner steps,
    // and the boards win (Robert, 5 Dec 2026, 17:01 UTC: exactly like the design).
    <ul className="tmc-week-strip" aria-label={t('hub.writingDays.stripLabel')} data-look-exempt="">
      {days.week.map((day) => {
        const state = writingDayState(day, days.today, days.streak);
        const weekday = weekdayOf(day.day, i18n.language, 'long');
        // "Monday" alone, or "Monday, wrote" / "Friday, today" / "Tuesday, rest day".
        const name = state === 'plain' ? weekday : t(`hub.writingDays.day.${state}`, { weekday });
        return (
          <li key={day.day} className={stateClass[state]}>
            {/* The full name for screen readers; the letter and the tick are for the eye. */}
            <span className="sr-only">{name}</span>
            <span aria-hidden="true">{weekdayOf(day.day, i18n.language, 'narrow')}</span>
            {state === 'wrote' && <Tick />}
          </li>
        );
      })}
    </ul>
  );
}
