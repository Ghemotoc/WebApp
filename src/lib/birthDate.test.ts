/**
 * Tests for the full date of birth helpers (DOB-1). The same examples as pgTAP 486, so the form and
 * the database agree.
 */
import { describe, expect, it } from 'vitest';

import { ageOnDay, birthDateOutcome, isoDay, readBirthDate, romanianDay } from './birthDate';

const today = { year: 2027, month: 3, day: 14 };

describe('readBirthDate', () => {
  it('reads a real day in the past', () => {
    expect(readBirthDate('14', '3', '2012', today)).toEqual({ year: 2012, month: 3, day: 14 });
  });

  it('refuses 31 February, an empty box and a two-digit year', () => {
    expect(readBirthDate('31', '2', '1990', today)).toBeNull();
    expect(readBirthDate('', '2', '1990', today)).toBeNull();
    expect(readBirthDate('1', '2', '90', today)).toBeNull();
  });

  it('refuses today, a day in the future and a year before 1900', () => {
    expect(readBirthDate('14', '3', '2027', today)).toBeNull();
    expect(readBirthDate('1', '1', '2030', today)).toBeNull();
    expect(readBirthDate('1', '1', '1899', today)).toBeNull();
  });

  it('accepts 29 February in a leap year only', () => {
    expect(readBirthDate('29', '2', '2008', today)).not.toBeNull();
    expect(readBirthDate('29', '2', '2009', today)).toBeNull();
  });
});

describe('ageOnDay', () => {
  it('counts a birthday only once it has come', () => {
    expect(ageOnDay({ year: 2014, month: 3, day: 14 }, today)).toBe(13);
    expect(ageOnDay({ year: 2014, month: 3, day: 15 }, today)).toBe(12);
  });

  it('gives someone born on 29 February a birthday on 1 March in other years', () => {
    expect(ageOnDay({ year: 2008, month: 2, day: 29 }, { year: 2021, month: 2, day: 28 })).toBe(12);
    expect(ageOnDay({ year: 2008, month: 2, day: 29 }, { year: 2021, month: 3, day: 1 })).toBe(13);
  });
});

describe('birthDateOutcome', () => {
  it('a 12-year-old is refused and a 13-year-old may join', () => {
    expect(birthDateOutcome({ year: 2014, month: 3, day: 15 }, false, today)).toBe('under_13');
    expect(birthDateOutcome({ year: 2014, month: 3, day: 14 }, false, today)).toBe('ok');
  });

  it('a 17-year-old is refused only while adults_only is on', () => {
    const seventeen = { year: 2009, month: 6, day: 1 };
    expect(birthDateOutcome(seventeen, true, today)).toBe('adults_only');
    expect(birthDateOutcome(seventeen, false, today)).toBe('ok');
  });

  it('no date yet asks for one', () => {
    expect(birthDateOutcome(null, false, today)).toBe('date_needed');
  });
});

describe('isoDay and romanianDay', () => {
  it('writes the day as the database does', () => {
    expect(isoDay({ year: 2012, month: 3, day: 4 })).toBe('2012-03-04');
  });

  it('reads the Romanian day, which starts two hours before UTC in winter', () => {
    expect(romanianDay(new Date('2027-01-31T22:30:00Z'))).toEqual({ year: 2027, month: 2, day: 1 });
  });
});
