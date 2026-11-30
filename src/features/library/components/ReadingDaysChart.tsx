/**
 * ReadingDaysChart: the last seven days as bars in the Library's Reading days (bundle READSET-2,
 * board C01-Library: "Reading days shows the chart and today's line").
 *
 * One bar a day, oldest on the left and today on the right, each under its short weekday. A day
 * with reading is a deep plum bar whose height follows its minutes against the target (or the
 * week's longest day when there is no target or a day went past it); a day without reading is a
 * short pale bar. Screen readers get a list with each day's full name and minutes, so the bars
 * themselves are hidden from them. Only the reader sees it (IDEAS-1b).
 * Who shows it: ReadingHabitNote. What it calls: nothing; the days come from my_reading_habit().
 */
import { useTranslation } from 'react-i18next';

import type { ReadingDay } from '@/features/reading-habit/api/readingHabit';
import { dateLocaleFor } from '@/lib/romania-time';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/** The tallest bar and the bar of a day without reading, in px (board C01). */
const tallestBar = 56;
const emptyBar = 16;

/** What the chart needs. */
interface ReadingDaysChartProps {
  days: readonly ReadingDay[];
  /** The daily target in minutes, or null. */
  target: number | null;
}

/**
 * A day's weekday name in the page's language, read from its "YYYY-MM-DD" date.
 *
 * @param day - the date
 * @param language - the page's language
 * @param length - "short" under the bar ("Sat"), "long" for screen readers ("Saturday")
 * @returns the weekday's name
 */
function weekdayName(day: string, language: string, length: 'short' | 'long'): string {
  // The date is read as midnight UTC and named in UTC, so the weekday never shifts by a zone.
  const date = new Date(`${day}T00:00:00Z`);
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    weekday: length,
    timeZone: 'UTC',
  }).format(date);
}

/**
 * A bar's height: a share of the tallest bar for the day's minutes, never below the empty bar.
 *
 * @param minutes - the day's minutes
 * @param scale - the minutes the tallest bar stands for
 * @returns the height in px
 */
function barHeight(minutes: number, scale: number): number {
  if (minutes === 0) return emptyBar;
  return Math.max(emptyBar, Math.round((tallestBar * Math.min(minutes, scale)) / scale));
}

/**
 * Renders the chart.
 *
 * @returns the seven bars as a list
 */
export function ReadingDaysChart({ days, target }: ReadingDaysChartProps) {
  const { t } = useLibraryTranslation();
  const { i18n } = useTranslation();
  // The tallest bar is the target, or the longest day when that is longer or there is no target.
  const scale = Math.max(target ?? 0, ...days.map((day) => day.minutes), 1);
  return (
    <ol
      aria-label={t('habit.chartLabel')}
      className="m-0 flex list-none items-end gap-4 p-0"
      data-testid="reading-days-chart"
    >
      {days.map((day) => (
        <li key={day.day} className="flex w-8 flex-col items-center gap-2">
          <span
            aria-hidden="true"
            className={`block w-full rounded-full ${day.minutes === 0 ? 'bg-tint' : 'bg-primary'}`}
            style={{ height: `${barHeight(day.minutes, scale)}px` }}
          />
          <span aria-hidden="true" className="type-meta text-ink-muted">
            {weekdayName(day.day, i18n.language, 'short')}
          </span>
          <span className="sr-only">
            {t('habit.chartDay', {
              day: weekdayName(day.day, i18n.language, 'long'),
              count: day.minutes,
            })}
          </span>
        </li>
      ))}
    </ol>
  );
}
