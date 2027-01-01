/**
 * End-to-end: the icons beside the topics of Help, the facts on For teachers and the two lists on
 * Together (S1-E20-25; chosen by DESIGN, 1 Jan 2027).
 * What it proves: each row has one, a screen reader hears the words only and the look rules hold by
 * day and at night. e2e/pages-fit-every-language.spec.ts tries the pages on a narrow phone.
 * Personas: none, as a visitor. Needs the seed.
 */
import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expect, test } from './support/test';

/** The pages, what holds the words, and how many of them have an icon. */
const places = [
  { address: '/help', words: 'main h2:has(svg)', count: 5, first: 'Start here' },
  { address: '/c/teachers', words: 'main dt:has(svg)', count: 5, first: 'Price' },
  { address: '/c/together', words: 'main h3:has(svg)', count: 2, first: 'Talk in the forums' },
];

test.describe('icons beside topics and rows', () => {
  for (const { address, words, count, first } of places) {
    test(`${address} has them beside the same words as before`, async ({ page }) => {
      await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
      await page.goto(address);
      await expect(page.locator(words)).toHaveCount(count);
      await expect(page.locator(words).first()).toHaveText(first);
      await expect(page.locator(`${words} svg:not([aria-hidden="true"])`)).toHaveCount(0);
    });

    test(`${address} keeps the look rules by day and at night`, async ({ page }) => {
      await page.goto(address);
      await expect(page.locator(words)).toHaveCount(count);
      await expectLookRules(page);
      await page.evaluate((key) => localStorage.setItem(key, 'night'), THEME_STORAGE_KEY);
      await page.reload();
      await expect(page.locator(words)).toHaveCount(count);
      await expectLookRules(page);
    });
  }
});
