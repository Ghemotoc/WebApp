/**
 * The Best time to publish grid's maths (story PREMIUM-4; board D22): seven days of 24 hours,
 * each cell shaded in one of five steps against the busiest hour, and the busiest cell named.
 * Who calls it: ../components/StatsHours.tsx. What it calls: dateLocaleFor for the weekday names;
 * it is pure (hoursGrid.test.ts).
 */
import { dateLocaleFor } from '@/lib/romania-time';

import type { StoryStats } from '../api/storyStats';

/** One hour of one weekday's reads. */
export type HourCell = NonNullable<StoryStats['hours']>[number];

/** The weekdays in order, 1 Monday to 7 Sunday (ISO). */
export const weekdays = [1, 2, 3, 4, 5, 6, 7] as const;

/** The hours of the day. */
export const hoursOfDay = Array.from({ length: 24 }, (_, hour) => hour);

/** The grid: a shade step 0 to 5 for each "weekday-hour" key (0 is none or fewer than 5). */
export interface HoursShades {
  steps: Map<string, number>;
  busiest: HourCell | null;
}

/** The key of one cell. */
export function cellKey(weekday: number, hour: number): string {
  return `${weekday}-${hour}`;
}

/**
 * Shades each cell against the busiest one.
 *
 * @param cells - the cells that have reads
 * @returns the shade steps and the busiest cell (null when every cell is under 5)
 */
export function shadeHours(cells: HourCell[]): HoursShades {
  // Step 1: the busiest cell sets the top step; cells under 5 stay unshaded.
  const shown = cells.filter((cell) => cell.reads !== null && cell.reads > 0);
  const busiest = shown.reduce<HourCell | null>(
    (best, cell) => (best === null || (cell.reads ?? 0) > (best.reads ?? 0) ? cell : best),
    null,
  );
  const most = busiest?.reads ?? 1;
  // Step 2: five even steps from a little to the most.
  const steps = new Map<string, number>();
  for (const cell of shown) {
    steps.set(
      cellKey(cell.weekday, cell.hour),
      Math.max(1, Math.ceil(((cell.reads ?? 0) / most) * 5)),
    );
  }
  return { steps, busiest };
}

/**
 * A weekday's name in the page's language.
 *
 * @param weekday - 1 Monday to 7 Sunday
 * @param language - the page's language
 * @param length - "short" (Mon) or "long" (Monday)
 * @returns the name
 */
export function weekdayName(weekday: number, language: string, length: 'short' | 'long'): string {
  // 2 Nov 2026 was a Monday, so 1 Nov plus the weekday number is that weekday.
  const day = new Date(Date.UTC(2026, 10, 1 + weekday));
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    weekday: length,
    timeZone: 'UTC',
  }).format(day);
}

/**
 * An hour as a time ("21:00").
 *
 * @param hour - 0 to 23
 * @returns the time
 */
export function hourName(hour: number): string {
  return `${String(hour).padStart(2, '0')}:00`;
}
