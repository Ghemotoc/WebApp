/**
 * ageFromDate: the age a typed date of birth gives today, so staff notice a slip before they save
 * it (S1-E2-28).
 *
 * Who calls it: MemberDetailForm and ManualDecisionForm. What it calls: src/lib/birthDate.ts.
 */
import { ageOnDay, readBirthDate, romanianDay, type CalendarDay } from '@/lib/birthDate';

/**
 * Works out the age.
 *
 * @param isoDate - "2001-05-14", or empty while nothing is typed
 * @param today - today's date (tests pass a fixed one)
 * @returns whole years, or null for no date, a day that doesn't exist or one that isn't past
 */
export function ageFromDate(isoDate: string, today: CalendarDay = romanianDay()): number | null {
  const [year = '', month = '', day = ''] = isoDate.split('-');
  const birthDate = readBirthDate(day, month, year, today);
  return birthDate === null ? null : ageOnDay(birthDate, today);
}
