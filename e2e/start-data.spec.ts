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
import { expectStillWhileLoading } from './support/layoutShift';

/** The pages whose whole first screen comes along. */
const startPages = [
  '/',
  '/c/about',
  '/discover',
  '/classics',
  '/forums',
  '/prompts/earlier',
  '/help',
  '/guides/start/beating-writers-block',
];

/**
 * The pages that must stay still. Read and the writing prompts are left out: the test database has
 * no published story and no started prompt, so the room kept for them gives way to one short line,
 * which never happens on a site with stories. e2e/prompts-page.spec.ts checks the prompts' page
 * with prompts on it, and e2e/prompt-library.spec.ts the library's own first screen.
 */
const stillPages = [
  ...startPages.filter((path) => path !== '/discover' && path !== '/prompts/earlier'),
  // These ask for their words themselves, and still keep the footer below the first screen
  // (S1-E5-46).
  '/guides',
  '/guides/start',
  '/guides/authors/robert',
  '/help/how-to-covers-and-pictures',
];

/**
 * What Read asks for itself, because it shows below the first screen (S1-E4-14): its lower rows,
 * and the list that tells whether there is any story at all, which no row waits for. Sending them
 * along would hold back the last lines of the page for rows nobody sees yet.
 */
const belowTheFirstScreen =
  /^(rpc\/(browse_stories .*"list_kind":"(updated|cookbooks|category)"|rising_writers )|categories\?)/;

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

/**
 * The list pages, which ask for their stories in the same words as the server (S1-E5-39): in the
 * plain language, in another one and on a later page.
 */
const listPages = [
  '/discover/all/classics',
  '/ro/discover/all/classics?page=2',
  '/discover/all/new',
  '/discover/c/poetry',
];

for (const path of listPages) {
  test(`${path} gets its stories with the page`, async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    const reads = readsOf(page);
    await page.goto(path, { waitUntil: 'networkidle' });
    await expect(page.locator('h1').first()).toBeVisible();
    // A category's page also has a row of its most read stories (21), which it asks for itself.
    const listReads = reads.filter(
      (read) => read.startsWith('rpc/browse_stories') && read.includes('"page_size":20'),
    );
    expect(listReads).toEqual([]);
    await context.close();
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
      (read) =>
        (path !== '/discover' || !belowTheFirstScreen.test(read)) &&
        // The story a guide points to shows further down the page (S1-E5-46).
        !(path.startsWith('/guides/') && read.startsWith('rpc/get_story_page')),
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
      await expectStillWhileLoading(await context.newPage(), path);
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
