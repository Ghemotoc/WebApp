/**
 * The date of birth group at sign-up in a real browser (DOB-1; boards H01d and H17): Day and Year
 * are typed, Month is a drop-down with the month names in the page language.
 *
 * Who uses it: every spec that fills the sign-up form (sign-up, invite links, the waiting list,
 * the country rules, ways to log in and the others that make an account through the form).
 * What it calls: Playwright's page or locator.
 */
import { type Locator, type Page } from '@playwright/test';
import { romanianDay } from '../../src/lib/birthDate';

/** The page's labels for the three parts, in each interface language a spec uses. */
const partLabels = {
  en: { day: 'Day', month: 'Month', year: 'Year' },
  ro: { day: 'Zi', month: 'Lună', year: 'An' },
} as const;

/**
 * Types a date of birth into the group.
 *
 * @param scope - the page, or the part of it that holds the form
 * @param isoDate - the date as YYYY-MM-DD, for example '1990-03-14'
 * @param language - the interface language on screen (English unless a spec says otherwise)
 * Errors: throws when the date isn't written as YYYY-MM-DD, so a typo fails the spec at once.
 */
export async function fillBirthDate(
  scope: Page | Locator,
  isoDate: string,
  language: keyof typeof partLabels = 'en',
): Promise<void> {
  // Step 1: split the date; the drop-down's values are the month numbers without a leading 0.
  const parts = /^(\d{4})-(\d{2})-(\d{2})$/.exec(isoDate);
  const [, year, month, day] = parts ?? [];
  if (year === undefined || month === undefined || day === undefined)
    throw new Error(`fillBirthDate needs YYYY-MM-DD, got "${isoDate}"`);
  const labels = partLabels[language];
  // Step 2: fill the three parts as a person would.
  await scope.getByLabel(labels.day, { exact: true }).fill(String(Number(day)));
  await scope.getByLabel(labels.month, { exact: true }).selectOption(String(Number(month)));
  await scope.getByLabel(labels.year, { exact: true }).fill(year);
}

/**
 * A 1 January date that makes someone this old today (their birthday this year has passed).
 * The year is Romania's, like the age rule's: on 31 December it changes two hours before UTC.
 *
 * @param years - the age wanted
 * @returns the date as YYYY-MM-DD
 */
export function bornYearsAgo(years: number): string {
  return `${romanianDay().year - years}-01-01`;
}
