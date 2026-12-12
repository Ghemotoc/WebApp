/**
 * The full date of birth: reading the three boxes, the exact age and what sign-up says about it
 * (DOB-1; Robert, 9 Dec 2026: a full date of birth for everyone; boards H01d, H17).
 *
 * Who uses it: the sign-up form (src/features/auth/), its rules (src/schemas/signUp.ts) and the
 * Finish account page (src/features/finish-account/).
 * The database is the authority: sign_up_birth_date(), person_age() and sign_up_age_outcome_for_age()
 * (supabase/migrations/…_dob1_birth_date.sql) apply the same rules again, and pgTAP 486 checks them.
 * Rules:
 * - A date of birth is a real calendar day, from 1 January 1900 up to yesterday at the latest
 *   (a day in the future is never a date of birth).
 * - The age is the number of birthdays passed, on Romanian dates (the first market), like the
 *   database's age_on(); someone born on 29 February has their birthday on 1 March in other years.
 * - Under 13 is refused; while adults_only is on, under 18 is refused too.
 */

/** A calendar day as numbers, so tests can fix "today". */
export interface CalendarDay {
  year: number;
  /** 1 to 12. */
  month: number;
  /** 1 to 31. */
  day: number;
}

/** What sign-up says about a date of birth, before anything is sent. */
export type BirthDateOutcome = 'ok' | 'date_needed' | 'under_13' | 'adults_only';

/** The earliest date of birth the database accepts (profiles_birth_date_is_plausible). */
const earliestBirthYear = 1900;

/**
 * Today's date in Romanian time.
 *
 * @param now - the moment to read (tests pass a fixed one)
 * @returns the year, month and day
 */
export function romanianDay(now: Date = new Date()): CalendarDay {
  const parts = new Intl.DateTimeFormat('en', {
    year: 'numeric',
    month: 'numeric',
    day: 'numeric',
    timeZone: 'Europe/Bucharest',
  }).formatToParts(now);
  const read = (type: string) => Number(parts.find((part) => part.type === type)?.value);
  return { year: read('year'), month: read('month'), day: read('day') };
}

/**
 * Whether one day comes before another.
 *
 * @param first - the first day
 * @param second - the second day
 * @returns true when first is earlier than second
 */
function isBefore(first: CalendarDay, second: CalendarDay): boolean {
  if (first.year !== second.year) return first.year < second.year;
  if (first.month !== second.month) return first.month < second.month;
  return first.day < second.day;
}

/**
 * Reads the three boxes as a day, when they make a real calendar day before today.
 *
 * @param day - the day as typed ("14")
 * @param month - the month chosen ("3"), '' while none is chosen
 * @param year - the year as typed ("2012")
 * @param today - today's date
 * @returns the day, or null when the boxes are empty, not a real day (31 February), before 1900
 *   or not in the past
 */
export function readBirthDate(
  day: string,
  month: string,
  year: string,
  today: CalendarDay,
): CalendarDay | null {
  // Step 1: digits only, with a four-digit year.
  if (!/^\d{1,2}$/.test(day.trim()) || !/^\d{1,2}$/.test(month) || !/^\d{4}$/.test(year.trim()))
    return null;
  const parts = { year: Number(year), month: Number(month), day: Number(day) };
  // Step 2: a real calendar day. Date rolls 31 February over to March, which gives it away.
  const asDate = new Date(Date.UTC(parts.year, parts.month - 1, parts.day));
  const isRealDay =
    asDate.getUTCFullYear() === parts.year &&
    asDate.getUTCMonth() === parts.month - 1 &&
    asDate.getUTCDate() === parts.day;
  // Step 3: from 1900 up to yesterday.
  if (!isRealDay || parts.year < earliestBirthYear || !isBefore(parts, today)) return null;
  return parts;
}

/**
 * The day as the database writes it ("2012-03-14").
 *
 * @param birthDate - the day
 * @returns the ISO date
 */
export function isoDay(birthDate: CalendarDay): string {
  const twoDigits = (value: number) => String(value).padStart(2, '0');
  return `${birthDate.year}-${twoDigits(birthDate.month)}-${twoDigits(birthDate.day)}`;
}

/**
 * The exact age on a day: the birthdays passed, as the database's age_on() counts them.
 *
 * @param birthDate - the date of birth
 * @param today - the day to count on
 * @returns the age in whole years
 */
export function ageOnDay(birthDate: CalendarDay, today: CalendarDay): number {
  const yearsApart = today.year - birthDate.year;
  // Before this year's birthday, one year fewer. 29 February counts as 1 March in other years,
  // so a month-and-day comparison gives the same answer as the database's age().
  const birthdayStillToCome =
    today.month < birthDate.month || (today.month === birthDate.month && today.day < birthDate.day);
  return birthdayStillToCome ? yearsApart - 1 : yearsApart;
}

/**
 * What sign-up says about a date of birth, before anything is sent.
 *
 * @param birthDate - the day read from the boxes, or null
 * @param isAdultsOnly - the adults_only flag
 * @param today - today's date
 * @returns the outcome; only 'ok' lets the form send
 */
export function birthDateOutcome(
  birthDate: CalendarDay | null,
  isAdultsOnly: boolean,
  today: CalendarDay,
): BirthDateOutcome {
  if (birthDate === null) return 'date_needed';
  const age = ageOnDay(birthDate, today);
  if (age < 13) return 'under_13';
  if (isAdultsOnly && age < 18) return 'adults_only';
  return 'ok';
}
