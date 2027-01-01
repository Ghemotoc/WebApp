/**
 * Tests for the country picker's list (src/lib/country-codes.ts; BUGS thread, 26 Nov 2026).
 * Who runs it: Vitest, in CI and in `npm test`.
 * It also reads supabase/schema.sql, the live schema, because the database holds the same list
 * (S1-E5-50).
 */
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

import { describe, expect, it } from 'vitest';

import { countryCodes } from './country-codes';

/** The codes in the database's site_country_codes(), in the order written there. */
function databaseCountryCodes(): string[] {
  const schema = readFileSync(resolve(process.cwd(), 'supabase/schema.sql'), 'utf8');
  const start = schema.indexOf('CREATE OR REPLACE FUNCTION "public"."site_country_codes"()');
  const end = schema.indexOf(';', schema.indexOf('::text[]', start));
  return Array.from(schema.slice(start, end).matchAll(/'([A-Z]{2})'/g), (match) => match[1] ?? '');
}

describe('the countries a person can say they live in', () => {
  it('leaves out the places where nobody lives', () => {
    // Antarctica and the uninhabited islands are not places anyone can live in.
    for (const uninhabited of ['AQ', 'BV', 'HM', 'GS', 'TF', 'IO', 'UM']) {
      expect(countryCodes).not.toContain(uninhabited);
    }
  });

  it('names every place with a capitalised name from the browser, in English and Romanian', () => {
    // Each code must have a real name, never the bare code and never a lower-case one.
    for (const language of ['en', 'ro']) {
      const names = new Intl.DisplayNames([language], { type: 'region' });
      for (const code of countryCodes) {
        const name = names.of(code) ?? code;
        expect(name).not.toBe(code);
        expect(name.charAt(0)).toBe(name.charAt(0).toLocaleUpperCase(language));
      }
    }
  });

  it('lists Mexico, Monaco and Moldova under their proper names', () => {
    // Robert saw "mexico City" and "monaco" on his phone (26 Nov 2026); our own names are right.
    const englishNames = new Intl.DisplayNames(['en'], { type: 'region' });
    expect(englishNames.of('MX')).toBe('Mexico');
    expect(englishNames.of('MC')).toBe('Monaco');
    expect(englishNames.of('MD')).toBe('Moldova');
    expect(countryCodes).toEqual(expect.arrayContaining(['MX', 'MC', 'MD']));
  });
  it('is the same list as the one in the database that says when a story is hidden everywhere', () => {
    expect(databaseCountryCodes()).toEqual(countryCodes);
  });
});
