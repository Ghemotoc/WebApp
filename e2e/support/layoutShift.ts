/**
 * layoutShift: checks that a page stays still while it loads on a slow connection (SPEED-2; shared
 * since S1-E11-107).
 *
 * Who calls it: e2e/start-data.spec.ts for the main pages, and the spec of a page that needs its own
 * test data (e2e/prompts-page.spec.ts). It calls the browser's own measure of jumps.
 */
import { expect, type Page } from '@playwright/test';

/** The most a page may move while it loads: Google's "good" (Core Web Vitals, layout shift). */
const LARGEST_GOOD_SHIFT = 0.1;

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

/**
 * Opens an address on a slow connection and checks that nothing on it jumps while it loads.
 *
 * @param page - a new browser page, nothing opened yet
 * @param address - the address to open
 */
export async function expectStillWhileLoading(page: Page, address: string): Promise<void> {
  await slowConnection(page);
  await countShifts(page);
  await page.goto(address, { waitUntil: 'networkidle' });
  await expect(page.locator('h1').first()).toBeVisible();
  const total = await page.evaluate(() => (window as unknown as ShiftWindow).shifts.total);
  expect(total).toBeLessThan(LARGEST_GOOD_SHIFT);
}
