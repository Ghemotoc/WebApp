/**
 * The apps offer the same countries for help numbers as the website (story S1-E16-30).
 *
 * What it reads: coveredCountries in src/features/safety/lib/countries.ts and in the apps'
 * SafetyCountries.kt. e2e/safety-contacts.spec.ts compares the website's list with the database.
 */
import { readFileSync } from 'node:fs';

import { expect, it } from 'vitest';

import { coveredCountries } from '../../src/features/safety/lib/countries';

const kotlinFile =
  'apps/kotlin/shared/data/src/commonMain/kotlin/tech/ghemotoc/data/SafetyCountries.kt';

it('the apps and the website cover the same countries, in the same order', () => {
  const codes = [...readFileSync(kotlinFile, 'utf8').matchAll(/"([A-Z]{2})"/g)];
  expect(codes.map((match) => match[1])).toEqual(coveredCountries);
});
