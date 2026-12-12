/**
 * The twelve month names in the interface language, for the month drop-downs of the date of birth
 * (S1-E2-02's month of birth; DOB-1's Day, Month and Year, boards H01d and H17).
 *
 * Who uses it: DateOfBirthField (src/features/auth/components/).
 * What it calls: Intl through dateLocaleFor (src/lib/romania-time.ts), so English reads as British.
 */
import { dateLocaleFor } from '@/lib/romania-time';

/**
 * The twelve month names in a language.
 *
 * @param language - the interface language
 * @returns January to December, as words
 */
export function monthNames(language: string): string[] {
  const format = new Intl.DateTimeFormat(dateLocaleFor(language), {
    month: 'long',
    timeZone: 'UTC',
  });
  return Array.from({ length: 12 }, (_unused, index) =>
    format.format(new Date(Date.UTC(2000, index, 1))),
  );
}
