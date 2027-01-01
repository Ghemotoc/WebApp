/**
 * The ways to the writing prompts and the Writers' hub, in a real browser (S1-E21-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor finds the prompts in the Write menu and in the footer, in their language;
 * - a writer finds the prompts and the hub on Write, with a story and without one, and the hub in
 *   the account menu;
 * - a new story leads to the prompts, except when the writer brought an idea along;
 * - "Every number" on the hub opens the numbers of every story;
 * - the links are 44 px tall on a phone, axe finds nothing serious and nothing scrolls sideways.
 * Personas: adult_writer, who has stories in the seed, and support, who has none. It changes only the
 * language of their accounts, and puts Romanian back afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import type { Browser, Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** The people of this spec: one with stories, one without. */
type Writer = 'adult_writer' | 'support';

/**
 * Sets the language of both accounts, which wins over the browser's.
 *
 * @param language - "en" for the tests, "ro" afterwards
 */
function setLanguage(language: 'en' | 'ro') {
  runSql(`update public.profiles set locale = '${language}' where id in (
    '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000011');`);
}

/**
 * Opens a page as one of the writers, in English.
 *
 * @param browser - the test's browser
 * @param writer - who is logged in
 * @param address - the page to open
 * @param width - the window's width
 * @returns the open page
 */
async function openAs(
  browser: Browser,
  writer: Writer,
  address: string,
  width = 1440,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(writer)).session);
  await context.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
    LANGUAGE_STORAGE_KEY,
  ] as const);
  const page = await context.newPage();
  // Without the fade-in, axe measures the colors the page settles on.
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto(address);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  return page;
}

test.describe('the ways to the prompts and the Writers’ hub', () => {
  test.beforeAll(() => setLanguage('en'));
  test.afterAll(() => setLanguage('ro'));

  test('a visitor finds the prompts in the Write menu and in the footer', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/prompts');
    await page.getByRole('banner').getByRole('button', { name: 'Scrie', exact: true }).click();
    await expect(
      page.getByRole('banner').getByRole('menuitem', { name: 'Teme de scris', exact: true }),
    ).toHaveAttribute('href', /\/prompts$/);
    await expect(
      page.getByRole('contentinfo').getByRole('link', { name: 'Teme de scris', exact: true }),
    ).toHaveAttribute('href', /\/prompts$/);
  });

  for (const writer of ['adult_writer', 'support'] as const) {
    for (const width of [1440, 390]) {
      test(`on Write at ${String(width)} px ${writer} finds the prompts and the hub`, async ({
        browser,
      }) => {
        const page = await openAs(browser, writer, '/write', width);
        const main = page.getByRole('main');
        const prompts = main.getByRole('link', { name: 'Writing prompts', exact: true });
        const hub = main.getByRole('link', { name: 'Writers’ hub', exact: true });
        await expect(prompts).toHaveAttribute('href', '/prompts');
        await expect(hub).toHaveAttribute('href', '/hub');
        // A finger needs 44 px, a mouse 24 px (WCAG 2.2, 2.5.8).
        const box = await prompts.boundingBox();
        expect(box?.height).toBeGreaterThanOrEqual(width < 1024 ? 44 : 24);
        const spill = await page.evaluate(
          () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
        );
        expect(spill).toBeLessThanOrEqual(0);
        const axe = await new AxeBuilder({ page }).include('main').analyze();
        expect(axe.violations.filter((found) => found.impact === 'serious')).toEqual([]);
        await page.context().close();
      });
    }
  }

  test('the account menu opens the Writers’ hub', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/write');
    await page.getByRole('button', { name: /^Account and settings/ }).click();
    await page
      .locator('#account-menu-panel')
      .getByRole('link', { name: 'Writers’ hub', exact: true })
      .click();
    await expect(page).toHaveURL(/\/hub$/);
    await page.context().close();
  });

  test('a new story leads to the prompts, unless the writer brought an idea', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/write/new');
    const link = page.getByRole('main').getByRole('link', { name: 'Pick a writing prompt.' });
    await link.click();
    await expect(page).toHaveURL(/\/prompts$/);
    await page.goto('/write/new?from=sketch');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(link).toHaveCount(0);
    await page.context().close();
  });

  test('Every number on the hub opens the numbers of every story', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/hub');
    await page.getByRole('link', { name: 'Every number' }).click();
    await expect(page).toHaveURL(/\/write\/stats$/);
    await page.context().close();
  });
});
