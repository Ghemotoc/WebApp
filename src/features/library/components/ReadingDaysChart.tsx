/**
 * ReadingDaysChart: the last seven days as bars in the Library's Reading days (bundle READSET-2;
 * redrawn to board C01 of the website new look, kit `.bars7`, NEWLOOK-6).
 *
 * As drawn: seven columns 12 px apart in a 110 px tall area, oldest on the left and today on the
 * right. Each bar (at most 36 px wide, rounded at the top) is the control edge colour, so it can be
 * told from the box (S1-E20-30), today's is the ink colour,
 * and its height is the day's minutes against the tallest of the target and the week's longest
 * day. A dashed line marks the daily target with "20 min" at its right end. Under each bar its
 * short weekday, and "Today" in bold under the last one. Screen readers get a list with each
 * day's full name and minutes, so the bars, the line and the short names are hidden from them.
 * Only the reader sees it (IDEAS-1b).
 * Who shows it: ReadingHabitNote. What it calls: nothing; the days come from my_reading_habit().
 */
import { useTranslation } from 'react-i18next';

import type { ReadingDay } from '@/features/reading-habit/api/readingHabit';
import { dateLocaleFor } from '@/lib/romania-time';
import { cn } from '@/lib/utils';

import { useLibraryTranslation } from '../registerLibraryTranslations';

/** The bars' area and the row of names under it, in px (kit .bars7: 110 and 22). */
const barArea = 110;
const nameRow = 22;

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
 * A height in the bars' area for some minutes.
 *
 * @param minutes - the minutes
 * @param scale - the minutes the full area stands for
 * @returns the height in px (a day with reading is at least 4 px, so it never vanishes)
 */
function heightFor(minutes: number, scale: number): number {
  if (minutes === 0) return 0;
  return Math.max(4, Math.round((barArea * Math.min(minutes, scale)) / scale));
}

/** The dashed target line with "20 min" at its right end. */
function TargetLine({ target, scale }: { target: number; scale: number }) {
  const { t } = useLibraryTranslation();
  return (
    <span
      aria-hidden="true"
      className="absolute inset-x-0 border-t-2 border-dashed border-control-border text-right type-meta font-semibold text-ink-muted"
      style={{ bottom: `${String(nameRow + heightFor(target, scale))}px` }}
    >
      <span className="relative -top-5">{t('habit.targetLine', { count: target })}</span>
    </span>
  );
}

/** One day's column: the bar, its short name under it, and the full words for screen readers. */
function DayColumn(props: { day: ReadingDay; scale: number; isToday: boolean }) {
  const { day, scale, isToday } = props;
  const { t } = useLibraryTranslation();
  const { i18n } = useTranslation();
  const shortName = isToday ? t('habit.todayBar') : weekdayName(day.day, i18n.language, 'short');
  return (
    <li
      className="relative flex items-end justify-center"
      style={{ height: `${String(barArea)}px` }}
    >
      <span
        aria-hidden="true"
        className={cn(
          'block w-full max-w-9 rounded-t-cover',
          isToday ? 'bg-ink' : 'bg-control-border',
        )}
        style={{ height: `${String(heightFor(day.minutes, scale))}px` }}
      />
      <span
        aria-hidden="true"
        className={cn(
          'absolute inset-x-0 top-full pt-1 text-center type-meta',
          isToday ? 'font-semibold text-ink' : 'text-ink-muted',
        )}
      >
        {shortName}
      </span>
      <span className="sr-only">
        {t('habit.chartDay', {
          day: weekdayName(day.day, i18n.language, 'long'),
          count: day.minutes,
        })}
      </span>
    </li>
  );
}

/**
 * Renders the chart.
 *
 * @returns the seven bars as a list, with the target line over them
 */
export function ReadingDaysChart({ days, target }: ReadingDaysChartProps) {
  const { t } = useLibraryTranslation();
  // The full area is the target, or the longest day when that is longer or there is no target.
  const scale = Math.max(target ?? 0, ...days.map((day) => day.minutes), 1);
  return (
    <div className="relative" style={{ height: `${String(barArea + nameRow)}px` }}>
      {target !== null && <TargetLine target={target} scale={scale} />}
      <ol
        aria-label={t('habit.chartLabel')}
        className="relative m-0 grid list-none grid-cols-7 items-end gap-3 p-0"
        data-testid="reading-days-chart"
      >
        {days.map((day, index) => (
          <DayColumn key={day.day} day={day} scale={scale} isToday={index === days.length - 1} />
        ))}
      </ol>
    </div>
  );
}
