/**
 * The periods of the Story stats page and the Romanian days each one covers (story PREMIUM-4;
 * boards D22 and D23).
 *
 * The totals are kept by Romanian date (Q7), so "today" is today in Bucharest, wherever the
 * writer is. Free writers choose "Since chapter 1" or "Last 30 days"; premium adds 7 days, 90
 * days, 12 months and two dates of their own.
 * Who calls it: ../components/StatsFilters.tsx and ../hooks/useStoryStats.ts. What it calls:
 * nothing; it is pure, so it is tested alone (statsPeriods.test.ts).
 */

/** Every period, in the order the board draws them. */
export const statsPeriods = ['7d', '30d', '90d', '12m', 'sinceStart', 'twoDates'] as const;

/** One period. */
export type StatsPeriod = (typeof statsPeriods)[number];

/** The periods a free writer may pick (board D23). */
export const freeStatsPeriods: readonly StatsPeriod[] = ['sinceStart', '30d'];

/** How far back "Since chapter 1" reaches: the longest period story_stats() takes (ten years). */
const sinceStartDays = 3650;

/** The days each rolling period covers, today included. */
const rollingDays: Record<'7d' | '30d' | '90d' | '12m', number> = {
  '7d': 7,
  '30d': 30,
  '90d': 90,
  '12m': 365,
};

/** A period's first and last Romanian days, "YYYY-MM-DD". */
export interface StatsDays {
  firstDay: string;
  lastDay: string;
}

/**
 * Today's date in Romania.
 *
 * @param now - the moment (the clock, or a fixed one in tests)
 * @returns "YYYY-MM-DD"
 */
export function romanianToday(now: Date): string {
  // en-CA writes dates as YYYY-MM-DD.
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Bucharest' }).format(now);
}

/**
 * A date some days before another.
 *
 * @param day - "YYYY-MM-DD"
 * @param days - how many days back (0 is the same day)
 * @returns "YYYY-MM-DD"
 */
export function daysBefore(day: string, days: number): string {
  const moment = new Date(`${day}T00:00:00Z`);
  moment.setUTCDate(moment.getUTCDate() - days);
  return moment.toISOString().slice(0, 10);
}

/**
 * The days a period covers.
 *
 * @param period - the period picked
 * @param today - today in Romania
 * @param ownDays - the writer's two dates, used only for "Two dates"
 * @returns the first and last days, or null when "Two dates" has a date missing or in the wrong order
 */
export function daysOfPeriod(
  period: StatsPeriod,
  today: string,
  ownDays: StatsDays,
): StatsDays | null {
  // Step 1: the writer's own dates must both be there, the first not after the last.
  if (period === 'twoDates') {
    const isComplete = ownDays.firstDay !== '' && ownDays.lastDay !== '';
    return isComplete && ownDays.firstDay <= ownDays.lastDay ? ownDays : null;
  }
  // Step 2: every other period ends today.
  if (period === 'sinceStart')
    return { firstDay: daysBefore(today, sinceStartDays), lastDay: today };
  return { firstDay: daysBefore(today, rollingDays[period] - 1), lastDay: today };
}

/**
 * The period before, which the totals are compared with: as many days, ending the day before.
 *
 * @param days - the period
 * @returns the period before
 */
export function periodBefore(days: StatsDays): StatsDays {
  const length =
    (Date.parse(`${days.lastDay}T00:00:00Z`) - Date.parse(`${days.firstDay}T00:00:00Z`)) /
      86_400_000 +
    1;
  return { firstDay: daysBefore(days.firstDay, length), lastDay: daysBefore(days.firstDay, 1) };
}
