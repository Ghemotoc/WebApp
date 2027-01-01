/**
 * The apps offer the same countries as the website (S1-E16-35).
 * Who calls it: npm test. What it reads: src/lib/country-codes.ts and the apps' WorldCountries.kt.
 */
import { readFileSync } from 'node:fs';
import { expect, it } from 'vitest';
import { countryCodes } from '../../src/lib/country-codes';

const appList =
  'apps/kotlin/shared/data/src/commonMain/kotlin/tech/ghemotoc/data/WorldCountries.kt';

it('the apps offer every country the website offers, in the same order', () => {
  const inApps = [...readFileSync(appList, 'utf8').matchAll(/\b[A-Z]{2}\b/g)].map(([code]) => code);
  expect(inApps).toEqual([...countryCodes]);
});
