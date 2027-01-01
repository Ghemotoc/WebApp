/**
 * The pages with real last names for characters, in a real browser (S1-E3-34).
 *
 * What it proves:
 * - the switch leads from first names to last names and back; it keeps the language where the other
 *   kind has a page for it, and leads to the main page where it hasn't;
 * - "Help me pick" first asks what is missing, and then gives a name of that kind, on either page;
 * - a last name's page has its own title, tips and questions, and never shows a first name;
 * - the names stand in the page's first HTML, before any script runs;
 * - by day and at night, on a phone and a computer, axe finds nothing serious;
 * - nothing is cut, overlaps or scrolls sideways, also with long words and at 200% zoom;
 * - without last names nothing on the first names' pages speaks of them.
 * Test data: a few Swedish and Japanese names (support/characterNames.ts), removed afterwards.
 */
import type { Page } from '@playwright/test';

import { checkScreen } from './support/accessibility';
import { removeCharacterNames, seedCharacterNames, seedLastNames } from './support/characterNames';
import { findCutTextProblems } from './support/cutText';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

/** The pages to look at: last names, and a first names' page that now has the switch. */
const pages = [
  '/character-last-names',
  '/character-last-names/swedish',
  '/character-last-names/swedish/w',
  '/character-names/swedish',
] as const;

/** The box "Help me pick". */
const helpOn = (page: Page) => page.getByRole('region', { name: 'Help me pick' });

/** The switch over the names. */
const switchOn = (page: Page) => page.getByRole('group', { name: 'First or last name?' });

test.describe('last names for characters', () => {
  test.use({ locale: 'en-GB' });
  test.beforeAll(() => {
    seedCharacterNames();
    seedLastNames();
  });
  test.afterAll(removeCharacterNames);

  test('the switch keeps the language where both kinds have it', async ({ page }) => {
    await page.goto('/character-names/swedish');
    await switchOn(page).getByRole('link', { name: 'Last names' }).click();
    await expect(page).toHaveURL(/\/character-last-names\/swedish$/);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(
      'Swedish last names and meanings',
    );
    const current = switchOn(page).getByRole('link', { name: 'Last names' });
    await expect(current).toHaveAttribute('aria-current', 'true');
    await switchOn(page).getByRole('link', { name: 'First names' }).click();
    await expect(page).toHaveURL(/\/character-names\/swedish$/);
    // Japanese has no last names here, so the switch leads to their main page.
    await page.goto('/character-names/japanese');
    await switchOn(page).getByRole('link', { name: 'Last names' }).click();
    await expect(page).toHaveURL(/\/character-last-names$/);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Last names for characters');
  });

  test('"Help me pick" asks what is missing and gives that kind', async ({ page }) => {
    await page.goto('/character-names/japanese');
    const help = helpOn(page);
    await expect(help.getByText('1 of 3')).toBeVisible();
    await help.getByRole('button', { name: 'A last name' }).click();
    await expect(help.getByRole('heading', { name: 'What do they speak at home?' })).toBeFocused();
    await expect(help.getByText('2 of 3')).toBeVisible();
    await expect(help.getByRole('button', { name: 'Japanese' })).toHaveCount(0);
    await help.getByRole('button', { name: 'Swedish' }).click();
    await expect(help.getByText('3 of 3')).toBeVisible();
    await help.getByRole('button', { name: 'R', exact: true }).click();
    await expect(help.getByText('Rosenqvist')).toBeVisible();
    await expect(help.getByText('Rose twig')).toBeVisible();
    await help.getByRole('button', { name: 'Start again' }).click();
    await expect(help.getByRole('heading', { name: 'What’s missing?' })).toBeFocused();
    await help.getByRole('button', { name: 'A first name' }).click();
    await help.getByRole('button', { name: 'Back' }).click();
    await expect(help.getByText('What’s missing?')).toBeVisible();
  });

  test('a last name page has its own words and no first name', async ({ page }) => {
    await page.goto('/character-last-names/swedish');
    const card = page.getByRole('region', { name: 'Who’s this?' });
    await expect(card.getByText('Swedish last name')).toBeVisible();
    await card.getByRole('button', { name: 'Surprise me' }).click();
    await expect(card.locator('[aria-live=polite]')).toHaveText(/^New name: (Lind|Ros|Åb|Öh|Wach)/);
    await expect(page.getByText('How to choose a last name for a character')).toBeVisible();
    await expect(page.getByText('Can I use a surname in my story?')).toBeVisible();
    await expect(page.getByText('Can I use a name in my story?')).toHaveCount(0);
    await page.getByRole('link', { name: 'Last names that start with Å' }).click();
    await expect(page).toHaveURL(/\/character-last-names\/swedish\/a-ring$/);
    await expect(page.getByRole('main').getByText('Åberg')).toBeVisible();
    await expect(page.getByRole('main').getByText('Åsa')).toHaveCount(0);
  });

  test('the first HTML holds the names and its own title', async ({ request }) => {
    const html = await (await request.get('/character-last-names/swedish/r')).text();
    expect(html).toContain('<li>Rosenqvist: Rose twig</li>');
    expect(html).toContain('Swedish last names that start with R');
    const romanian = await (await request.get('/ro/character-last-names/swedish/r')).text();
    expect(romanian).toContain('<li>Rosenqvist: Crenguță de trandafir</li>');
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

  test('without last names nothing leads to them', async ({ page }) => {
    seedCharacterNames();
    await page.goto('/character-names/swedish');
    await expect(helpOn(page).getByText('1 of 2')).toBeVisible();
    await expect(switchOn(page)).toHaveCount(0);
    await expect(page.locator('a[href*="character-last-names"]')).toHaveCount(0);
    await page.goto('/character-last-names');
    await expect(page.getByRole('heading', { name: 'This page isn’t here' })).toBeVisible();
  });
});
