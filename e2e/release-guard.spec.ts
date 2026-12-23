/**
 * A page opened in the middle of a release (story S1-E1-15): one of its files isn't on the server
 * yet, so the page loads itself again and starts.
 *
 * What it runs: public/release-guard.js in a real browser, with a file that answers 404 the way
 * Cloudflare does while a release goes out.
 */
import type { Page } from '@playwright/test';

import { expect, test } from './support/test';

/**
 * Makes one kind of file missing for the first loads of the page.
 *
 * @param page - the browser's page
 * @param pattern - which files, by address
 * @param missingTimes - how many times the file is missing before it is there
 * @param address - the page that gets opened
 * @returns a function that says how many times the page itself was loaded
 */
async function missAFile(
  page: Page,
  pattern: RegExp,
  missingTimes: number,
  address = '/help',
): Promise<() => number> {
  let pageLoads = 0;
  // Count each load of the page itself, so the file is missing for whole loads, not single asks.
  await page.route(`**${address}`, async (route) => {
    pageLoads += 1;
    await route.continue();
  });
  await page.route(pattern, async (route) => {
    if (pageLoads > missingTimes) await route.continue();
    else await route.fulfill({ status: 404, contentType: 'text/html', body: 'Not found' });
  });
  return () => pageLoads;
}

/**
 * Checks that the page loaded this often and that the app then drew. The server writes the page's
 * words into its HTML, so a heading proves nothing; the placeholder leaves only when the app draws.
 *
 * @param page - the browser's page
 * @param pageLoads - the counter from missAFile()
 * @param expected - how many loads it should take
 */
async function expectStartedAfter(page: Page, pageLoads: () => number, expected: number) {
  await expect.poll(pageLoads, { timeout: 20_000 }).toBe(expected);
  await expect(page.locator('#boot-skeleton')).toHaveCount(0);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
}

test('a page whose first script is missing for a moment loads again and starts', async ({
  page,
}) => {
  const pageLoads = await missAFile(page, /\/assets\/index-[^/]+\.js$/, 1);
  await page.goto('/help');
  await expectStartedAfter(page, pageLoads, 2);
});

test('a page starts when a file its first script imports was missing twice', async ({ page }) => {
  const pageLoads = await missAFile(page, /\/assets\/brand-[^/]+\.js$/, 2);
  await page.goto('/help');
  await expectStartedAfter(page, pageLoads, 3);
});

test('a page whose style sheet is missing for a moment loads again with its look', async ({
  page,
}) => {
  const pageLoads = await missAFile(page, /\/assets\/index-[^/]+\.css$/, 1);
  await page.goto('/help');
  await expectStartedAfter(page, pageLoads, 2);
});

test('a page with every file loads once', async ({ page }) => {
  const pageLoads = await missAFile(page, /\/assets\/index-[^/]+\.js$/, 0);
  await page.goto('/help');
  await expectStartedAfter(page, pageLoads, 1);
  // Longer than the guard's first wait, so a needless second load would show.
  await page.waitForTimeout(2500);
  expect(pageLoads()).toBe(1);
});

test('words typed on the Join page stay when only the style sheet was missing', async ({
  page,
}) => {
  // Act as if the page had already loaded again twice, so the guard waits ten seconds: enough time
  // to type on a slow computer too.
  await page.addInitScript(() =>
    sessionStorage.setItem('releaseGuardTries', JSON.stringify([Date.now(), Date.now()])),
  );
  const pageLoads = await missAFile(page, /\/assets\/index-[^/]+\.css$/, 1, '/sign-up');
  await page.goto('/sign-up');
  const email = page.getByLabel('Email', { exact: true });
  await email.pressSequentially('writer@example.test');
  // Longer than the wait, so a reload would have happened by now.
  await page.waitForTimeout(12_000);
  await expect(email).toHaveValue('writer@example.test');
  expect(pageLoads()).toBe(1);
});
