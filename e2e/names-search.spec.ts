/**
 * The search for names by what they mean (S1-E3-35; Robert, 31 Dec 2026, 23:19 UTC).
 *
 * What it proves:
 * - a visitor searches with the button or Enter, and nothing starts while they type;
 * - the heading says what was found; ten names show first and "More names" the rest;
 * - a word no name means gives close spellings and says so; a word like nothing gives a hint;
 * - a Romanian word, with or without accents, finds the same names, and another word for it too;
 * - on a language's page only its names come;
 * - "Clear search" brings the ten names back and the focus to the field;
 * - the word stands in no address and is kept nowhere in the browser;
 * - by day and at night axe finds nothing, and long words fit from 320 px and at 200% zoom.
 * Test data: a few names and meanings, removed afterwards.
 */
import type { Page } from '@playwright/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import {
  removeCharacterNames,
  seedCharacterNames,
  seedNameMeanings,
} from './support/characterNames';
import { findCutTextProblems } from './support/cutText';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

const field = (page: Page) => page.getByRole('searchbox');
const heading = (page: Page) => page.locator('#names-ten');
/** The cards or rows in the box of the ten names. */
const names = (page: Page) =>
  page.locator('section[aria-labelledby="names-ten"] ul').first().getByRole('listitem');

/** Types a word and presses Enter. */
async function searchFor(page: Page, word: string) {
  await field(page).fill(word);
  await field(page).press('Enter');
}

test.describe('search by meaning', () => {
  test.use({ locale: 'en-GB' });
  test.beforeAll(() => {
    seedCharacterNames();
    seedNameMeanings();
  });
  test.afterAll(() => removeCharacterNames());

  test('a word finds the names that mean it, and only after the button', async ({ page }) => {
    await page.goto('/character-names');
    await expect(heading(page)).toHaveText('Names and meanings');
    await field(page).fill('Stars');
    await page.waitForTimeout(400);
    await expect(heading(page)).toHaveText('Names and meanings');
    await page.getByRole('button', { name: 'Search', exact: true }).last().click();
    await expect(heading(page)).toHaveText('Names that mean Stars');
    await expect(names(page)).toHaveCount(10);
    await expect(names(page).first()).toContainText('Star');
    await page.getByRole('button', { name: 'More names' }).click();
    await expect(names(page)).toHaveCount(11);
    await expect(page.getByRole('button', { name: 'More names' })).toBeHidden();
    await expect(page.getByText('There may be more', { exact: false })).toBeVisible();
  });

  test('on a phone the found names all show, and the ten by chance come back', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('/character-names');
    // The label stands above the word, so the example in the empty field isn't cut.
    const label = await page.getByText('Search by meaning', { exact: true }).boundingBox();
    const word = await field(page).boundingBox();
    expect((label?.y ?? 0) + (label?.height ?? 0)).toBeLessThanOrEqual(word?.y ?? 0);
    await searchFor(page, 'star');
    await expect(names(page).filter({ visible: true })).toHaveCount(10);
    await expect(field(page)).toBeFocused();
    await page.getByRole('button', { name: 'Clear search' }).click();
    await expect(heading(page)).toHaveText('Names and meanings');
    await expect(field(page)).toBeFocused();
    await expect(field(page)).toHaveValue('');
    await expect(names(page).filter({ visible: true })).toHaveCount(3);
  });

  test('without a meaning come close spellings, and the page says so', async ({ page }) => {
    await page.goto('/character-names');
    await searchFor(page, 'ylvas');
    await expect(heading(page)).toHaveText('No name here means ylvas');
    await expect(page.getByText('But these are spelled almost like it.')).toBeVisible();
    await expect(names(page)).toHaveText([/Ylva/]);
    await searchFor(page, 'zzzqq');
    await expect(page.getByText('Try a simpler word, like star.')).toBeVisible();
    await expect(heading(page)).toHaveText('No name here means zzzqq');
  });

  test('a Romanian word finds the same names, and so does another word for it', async ({
    page,
  }) => {
    await page.goto('/ro/character-names');
    await searchFor(page, 'STEA');
    await expect(heading(page)).toHaveText('Nume care înseamnă STEA');
    await expect(names(page)).toHaveCount(10);
    await searchFor(page, 'curajos');
    await expect(names(page)).toHaveText([/Öjvind\s*Curaj/]);
  });

  for (const { theme, gray } of [
    { theme: 'light', gray: 'rgb(95, 82, 102)' },
    { theme: 'dark', gray: 'rgb(161, 161, 170)' },
  ] as const) {
    test(`the gray words in the empty field are easy to read, ${theme}`, async ({ page }) => {
      await page.emulateMedia({ colorScheme: theme });
      await page.goto('/character-names');
      const field = page.getByRole('searchbox');
      await expect(field).toBeVisible();
      // axe doesn't look at these words, so the test reads their colour: solid, never see-through.
      const color = await field.evaluate((input) => getComputedStyle(input, '::placeholder').color);
      expect(color).toBe(gray);
    });
  }

  test('on the page of a language only its names come', async ({ page }) => {
    await page.goto('/character-names/japanese');
    await searchFor(page, 'star');
    await expect(heading(page)).toHaveText('Names that mean star');
    await expect(names(page)).toHaveCount(1);
  });

  test('the word stands in no address and is kept nowhere', async ({ page }) => {
    const addresses: string[] = [];
    page.on('request', (request) => addresses.push(request.url()));
    await page.goto('/character-names');
    await searchFor(page, 'qwertystar');
    await expect(heading(page)).toHaveText('No name here means qwertystar');
    addresses.push(page.url());
    expect(addresses.filter((address) => address.includes('qwertystar'))).toEqual([]);
    const kept = await page.evaluate(
      () => JSON.stringify(localStorage) + JSON.stringify(sessionStorage) + document.cookie,
    );
    expect(kept).not.toContain('qwertystar');
    expect(await page.title()).not.toContain('qwertystar');
  });

  for (const theme of ['light', 'night'] as const) {
    test(`everybody can use the results, ${theme}`, async ({ page }) => {
      for (const width of [390, 1440]) {
        const view = { address: '/character-names', width, theme, language: 'en' } as const;
        await checkScreen(page, view, async () => {
          await searchFor(page, 'star');
          await expect(heading(page)).toHaveText('Names that mean star');
        });
      }
    });
  }

  for (const [width, height, zoom] of [
    [320, 800, 1],
    [640, 400, 2],
  ] as const) {
    test(`long words fit at ${String(width)} px, zoom ${String(zoom)}`, async ({ browser }) => {
      const context = await browser.newContext({
        viewport: { width, height },
        deviceScaleFactor: zoom,
      });
      await context.addInitScript(
        ([languageKey, pseudoKey]) => {
          localStorage.setItem(languageKey, 'en');
          localStorage.setItem(pseudoKey, 'on');
        },
        [LANGUAGE_STORAGE_KEY, PSEUDO_LOCALE_STORAGE_KEY] as const,
      );
      const page = await context.newPage();
      await page.goto('/character-names');
      // A word as long as the field allows.
      await searchFor(page, 'Donaudampfschifffahrtsgesellschaftskapitänswitwenrente');
      await expect(heading(page)).toContainText('Donaudampf');
      const spill = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth,
      );
      expect(spill, await elementsPastTheEdge(page)).toBeLessThanOrEqual(0);
      expect([...(await findOverlaps(page)), ...(await findCutTextProblems(page))]).toEqual([]);
      await context.close();
    });
  }
});
