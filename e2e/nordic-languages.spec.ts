/**
 * The Nordic interface languages and the first-visit language from the browser's own language,
 * in a real browser (bundle MARKETS-2, part a; story S1-E11-31; by browser language since LANG-3,
 * Robert, 17 Dec 2026, which replaced the language from the visitor's country).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a closed language shows in no menu: the footer offers English and Română only;
 * - a first-time visitor whose browser prefers Swedish reads in English while Swedish is closed,
 *   one whose browser prefers Romanian in Romanian, and a choice made in this browser wins over
 *   the browser (checked on the page's lang);
 * - once staff open Swedish, the footer offers Svenska, and the page reads in Swedish (S1-E18-05),
 *   never as raw keys;
 * - axe finds nothing serious, and nothing scrolls sideways at 390, 768 and 1440 px.
 * Test data: Swedish is opened by SQL for one test and closed again afterwards (the workers run
 * one at a time, playwright.config.ts, so no other spec sees it open).
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY, screenWidths } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { footerLanguageButton } from './support/footerLanguage';

/**
 * Opens the footer's Language menu (NEWLOOK-2) and returns its choices.
 *
 * @param page - the browser page
 * @returns the menu's languages
 */
async function footerLanguageChoices(page: Page) {
  await footerLanguageButton(page).click();
  return page.getByRole('contentinfo').getByRole('menuitemradio');
}

/**
 * Opens the home page as a first-time visitor whose browser prefers one language.
 *
 * @param browser - the test's browser
 * @param locale - the browser's language, such as "sv-SE"
 * @param setUp - anything to do on the page before it opens (a saved choice)
 * @returns the open page
 */
async function visitWithBrowserLanguage(
  browser: Browser,
  locale: string,
  setUp?: (page: Page) => Promise<unknown>,
): Promise<Page> {
  const context = await browser.newContext({ locale });
  const page = await context.newPage();
  if (setUp !== undefined) await setUp(page);
  await page.goto('/');
  return page;
}

test.describe('Nordic languages (MARKETS-2a)', () => {
  test.describe.configure({ mode: 'serial' });
  // Swedish starts closed, and is closed again whatever a test did.
  test.afterAll(() => runSql(`update public.languages set status = 'closed' where code = 'sv';`));

  test('a closed language shows in no menu', async ({ page }) => {
    await page.goto('/');
    const options = await footerLanguageChoices(page);
    await expect(options).toHaveText(['English', 'Română']);
  });

  test('a first-time visitor whose browser prefers Swedish reads in English while it is closed', async ({
    browser,
  }) => {
    const page = await visitWithBrowserLanguage(browser, 'sv-SE');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
  });

  test('a first-time visitor whose browser prefers Romanian reads in Romanian', async ({
    browser,
  }) => {
    const page = await visitWithBrowserLanguage(browser, 'ro-MD');
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
  });

  test('a language chosen in this browser wins over the browser language', async ({ browser }) => {
    const page = await visitWithBrowserLanguage(browser, 'en-GB', (newPage) =>
      newPage.addInitScript((key) => localStorage.setItem(key, 'ro'), LANGUAGE_STORAGE_KEY),
    );
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
  });

  test('once Swedish is open, a Swedish browser reads the site in Swedish', async ({ browser }) => {
    runSql(`update public.languages set status = 'open' where code = 'sv';`);
    const page = await visitWithBrowserLanguage(browser, 'sv-SE');

    // The page says it is Swedish, and the footer offers Svenska as the choice made.
    await expect(page.locator('html')).toHaveAttribute('lang', 'sv');
    await expect(await footerLanguageChoices(page)).toHaveText(['English', 'Română', 'Svenska']);
    // The interface text and the home page's own text (from the CMS) are both Swedish, and no raw key
    // shows.
    await page.keyboard.press('Escape');
    await expect(
      page.getByRole('contentinfo').getByRole('button', { name: 'Språk', exact: true }),
    ).toBeVisible();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(
      'Läs mer. Skriv mer. Prata om det.',
    );
    await expect(page.getByText(/^[a-z]+(\.[a-zA-Z]+)+$/)).toHaveCount(0);

    // Let the cards finish fading in, so axe measures their final colours.
    await waitForAnimationsToFinish(page);
    // Reduce motion ends every animation at once, so axe measures the colours the screen
    // settles on, not a fade half-way through (as in e2e/support/accessibility.ts; FINAL-1).
    await page.emulateMedia({ reducedMotion: 'reduce' });
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    const serious = results.violations.filter((violation) =>
      ['serious', 'critical'].includes(violation.impact ?? ''),
    );
    expect(serious).toEqual([]);
  });

  for (const width of screenWidths) {
    test(`the footer menu with three languages fits at ${width} px`, async ({ page }) => {
      runSql(`update public.languages set status = 'open' where code = 'sv';`);
      await page.setViewportSize({ width, height: 900 });
      await page.goto('/');
      await expect(await footerLanguageChoices(page)).toHaveCount(3);
      const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(pageWidth).toBeLessThanOrEqual(width);
    });
  }
});
