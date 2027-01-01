/**
 * The pages with real names for characters, in a real browser (S1-E3-28).
 *
 * What it proves:
 * - a visitor gets a new name with one press: no reload, no new address, and it is read out;
 * - typing in "Find a language" leaves only the matches, and Enter picks the last one left;
 * - "Help me pick" asks for a language and a letter, and skips the letter where there are none;
 * - a page speaks of meanings only when one of its names has one;
 * - a language leads to its letters, and the keyboard alone reaches them;
 * - the names stand in the page's first HTML, before any script runs;
 * - by day and at night, on a phone and a computer, axe finds nothing serious;
 * - nothing is cut, overlaps or scrolls sideways, also with long words and at 200% zoom;
 * - without names the page isn't here.
 * Test data: a few Swedish and Japanese names (support/characterNames.ts), removed afterwards.
 */
import type { Page } from '@playwright/test';

import { checkScreen } from './support/accessibility';
import { removeCharacterNames, seedCharacterNames } from './support/characterNames';
import { findCutTextProblems } from './support/cutText';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

/** The three kinds of page: the main page, a language and a letter. */
const pages = [
  '/character-names',
  '/character-names/swedish',
  '/character-names/swedish/e',
  '/character-names/japanese',
] as const;

/** The box "Help me pick". */
const helpOn = (page: Page) => page.getByRole('region', { name: 'Help me pick' });

test.describe('names for characters', () => {
  test.use({ locale: 'en-GB' });
  test.beforeAll(seedCharacterNames);
  test.afterAll(removeCharacterNames);

  test('one press brings a new name in place and reads it out', async ({ page }) => {
    await page.goto('/character-names/swedish');
    const card = page.getByRole('region', { name: 'Who’s this?' });
    await expect(card.getByText('Swedish first name')).toBeVisible();
    await card.getByRole('button', { name: 'Surprise me' }).click();
    await expect(card.locator('[aria-live=polite]')).toHaveText(/^New name: .+/);
    await expect(page).toHaveURL(/\/character-names\/swedish$/);
  });

  test('typing leaves only the languages that match, and Enter picks the last one', async ({
    page,
  }) => {
    await page.goto('/character-names');
    const help = helpOn(page);
    await expect(help.getByRole('listitem')).toHaveCount(3);
    await help.getByLabel('Find a language').fill('swe');
    await expect(help.getByRole('listitem')).toHaveText(['Swedish']);
    await help.getByLabel('Find a language').press('Enter');
    await expect(help.getByText('Which letter does it start with?')).toBeVisible();
    await help.getByRole('button', { name: 'Y', exact: true }).click();
    await expect(help.getByText('Ylva')).toBeVisible();
    await expect(help.getByText('She-wolf')).toBeVisible();
    await help.getByRole('button', { name: 'Start again' }).click();
    await expect(help.getByText('What do they speak at home?')).toBeVisible();
  });

  test('a language without letter pages gives a name at once', async ({ page }) => {
    await page.goto('/character-names');
    await helpOn(page).getByRole('button', { name: 'Japanese' }).click();
    await expect(helpOn(page).getByText('Japanese', { exact: true })).toBeVisible();
    await expect(helpOn(page).getByText('Which letter does it start with?')).toHaveCount(0);
  });

  test('a page speaks of meanings only when one of its names has one', async ({ page }) => {
    await page.goto('/character-names/japanese');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Japanese names');
    await expect(page.getByText('Find the nickname')).toBeVisible();
    await expect(page.getByRole('main').getByText(/meaning|origin/i)).toHaveCount(0);
    await page.goto('/character-names/swedish');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Swedish names and meanings');
    await expect(page.getByText('Look at the meaning')).toBeVisible();
    await expect(page.getByText('If there’s nothing under a name')).toBeVisible();
  });

  test('the keyboard alone goes from the languages to a letter', async ({ page }) => {
    await page.goto('/character-names');
    const swedish = page.getByRole('navigation').getByRole('link', { name: 'Swedish' });
    await swedish.focus();
    await page.keyboard.press('Enter');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Swedish names and meanings');
    await page.getByRole('link', { name: 'First names that start with Å' }).focus();
    await page.keyboard.press('Enter');
    await expect(page).toHaveURL(/\/character-names\/swedish\/a-ring$/);
    await expect(page.getByRole('main').getByText('Åsa')).toBeVisible();
  });

  test('the first HTML holds the names and its own title', async ({ request }) => {
    const html = await (await request.get('/character-names/swedish/y')).text();
    expect(html).toContain('<li>Ylva: She-wolf</li>');
    expect(html).toContain('Swedish names that start with Y');
    const romanian = await (await request.get('/ro/character-names/swedish/y')).text();
    expect(romanian).toContain('<li>Ylva: Lupoaică</li>');
  });

  for (const theme of ['light', 'night'] as const) {
    for (const width of [390, 1440] as const) {
      test(`everybody can use the pages at ${String(width)} px, ${theme}`, async ({ page }) => {
        for (const address of pages) {
          await checkScreen(page, { address, width, theme, language: 'en' });
        }
      });
    }
  }

  for (const [width, height, zoom] of [
    [320, 800, 1],
    [640, 400, 2],
    [1024, 900, 1],
  ] as const) {
    test(`long words fit at ${String(width)} px, zoom ${String(zoom)}`, async ({ browser }) => {
      const viewport = { width, height };
      const context = await browser.newContext({
        viewport,
        deviceScaleFactor: zoom,
        locale: 'en-GB',
        reducedMotion: 'reduce',
      });
      await context.addInitScript(
        (key) => localStorage.setItem(key, 'on'),
        PSEUDO_LOCALE_STORAGE_KEY,
      );
      const page = await context.newPage();
      for (const address of pages) {
        await page.goto(address);
        await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
        await page.waitForLoadState('networkidle');
        const spill = await page.evaluate(
          () => document.documentElement.scrollWidth - window.innerWidth,
        );
        expect(spill, await elementsPastTheEdge(page)).toBeLessThanOrEqual(0);
        expect([...(await findOverlaps(page)), ...(await findCutTextProblems(page))]).toEqual([]);
      }
    });
  }

  test("without names the page isn't here", async ({ page }) => {
    removeCharacterNames();
    await page.goto('/character-names');
    await expect(page.getByRole('heading', { name: 'This page isn’t here' })).toBeVisible();
    seedCharacterNames();
  });
});
