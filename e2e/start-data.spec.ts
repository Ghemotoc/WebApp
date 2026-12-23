/**
 * The first screen arrives with the page (SPEED-2; Robert, 22 Dec 2026: "The site is very slow"),
 * in a real browser.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves: the main pages ask the database nothing while they draw their first screen,
 * because the server sent the answers along (server/start-data.ts); a visitor who chose another
 * language in this browser still gets the page in it; and nothing on the page jumps while it loads.
 * When the first test fails, it names the read that a screen now makes and startReadsFor() doesn't:
 * add it there.
 * Test data: the seed stories; nothing is changed.
 */
import type { Page } from '@playwright/test';

import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';

/** The pages whose whole first screen comes along. */
const startPages = ['/', '/c/about', '/discover', '/classics', '/forums', '/help'];

/**
 * The pages that must stay still. Read is left out: the test database has no published story, so
 * its grey rows give way to one short line, which never happens on a site with stories.
 */
const stillPages = startPages.filter((path) => path !== '/discover');

/**
 * What Read asks for itself, because it shows below the first screen (S1-E4-14): its lower rows,
 * and the list that tells whether there is any story at all, which no row waits for. Sending them
 * along would hold back the last lines of the page for rows nobody sees yet.
 */
const belowTheFirstScreen =
  /^(rpc\/(browse_stories .*"list_kind":"(updated|cookbooks|category)"|rising_writers )|categories\?)/;

/** The most a page may move while it loads: Google's "good" (Core Web Vitals, layout shift). */
const LARGEST_GOOD_SHIFT = 0.1;

/**
 * Notes every read a page asks the server or the database for.
 *
 * @param page - the browser page
 * @returns the list, filled while the page loads
 */
function readsOf(page: Page): string[] {
  const reads: string[] = [];
  page.on('request', (request) => {
    if (request.method() === 'OPTIONS') return;
    const address = request.url();
    if (!address.includes('/rest/v1/') && !address.includes('/api/signup-context')) return;
    reads.push(`${address.split('/rest/v1/').at(-1)} ${request.postData() ?? ''}`);
  });
  return reads;
}

/** Where the page keeps the sum of its own jumps (see countShifts). */
type ShiftWindow = Window & { shifts: { total: number } };

/**
 * Slows the connection to about 20 megabits a second with a 50 ms trip. On this machine's own
 * instant connection every part of a page arrives at once, and a real visitor's jumps never show.
 *
 * @param page - the browser page, before it opens an address
 */
async function slowConnection(page: Page): Promise<void> {
  const devTools = await page.context().newCDPSession(page);
  await devTools.send('Network.enable');
  await devTools.send('Network.emulateNetworkConditions', {
    offline: false,
    latency: 50,
    downloadThroughput: 2_500_000,
    uploadThroughput: 1_000_000,
  });
}

/**
 * Adds up every jump the browser itself measures, from the first paint on.
 *
 * @param page - the browser page, before it opens an address
 */
async function countShifts(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const shifts = { total: 0 };
    Object.assign(window, { shifts });
    new PerformanceObserver((list) => {
      for (const entry of list.getEntries()) {
        shifts.total += (entry as PerformanceEntry & { value: number }).value;
      }
    }).observe({ type: 'layout-shift', buffered: true });
  });
}

for (const path of startPages) {
  test(`${path} draws its first screen without asking the database again`, async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    const reads = readsOf(page);
    await page.goto(path, { waitUntil: 'networkidle' });
    await expect(page.locator('h1').first()).toBeVisible();
    const firstScreenReads = reads.filter(
      (read) => path !== '/discover' || !belowTheFirstScreen.test(read),
    );
    expect(firstScreenReads).toEqual([]);
    await context.close();
  });
}

for (const path of stillPages) {
  for (const width of [390, 1440]) {
    test(`${path} stays still while it loads at ${width} px on a slow connection`, async ({
      browser,
    }) => {
      const context = await browser.newContext({
        locale: 'en-GB',
        viewport: { width, height: 900 },
      });
      const page = await context.newPage();
      await slowConnection(page);
      await countShifts(page);
      await page.goto(path, { waitUntil: 'networkidle' });
      await expect(page.locator('h1').first()).toBeVisible();
      const total = await page.evaluate(() => (window as unknown as ShiftWindow).shifts.total);
      expect(total).toBeLessThan(LARGEST_GOOD_SHIFT);
      await context.close();
    });
  }
}

test('a visitor who chose Romanian here reads Romanian, whatever the browser asks for', async ({
  browser,
}) => {
  const context = await browser.newContext({ locale: 'en-GB' });
  await context.addInitScript((key) => localStorage.setItem(key, 'ro'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/help');
  await expect(page).toHaveURL(/\/ro\/help$/);
  await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
  await expect(page.locator('h1').first()).toBeVisible();
  await context.close();
});
