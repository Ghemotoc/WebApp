/**
 * The first visit in the browser's own language, from the first word on, in a real browser
 * (S1-E18-27; measured live on 24 Dec 2026: a German browser saw the English heading for more than a
 * second before its own).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the home page, Help and Read show no English heading to a German, Swedish or Norwegian browser,
 *   and the address names the language;
 * - the page brought its answers in that language, so nothing is asked in English;
 * - a heading that has shown stays, in English too;
 * - a saved choice still wins, and nothing is saved by the first visit;
 * - a language staff closed gives English, also on a page that came without the open languages.
 * Test data: opens the released languages and closes them again; the workers run one at a time.
 */
import type { Browser, Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

/** What noteHeadings() writes down in the page. */
interface NotedWindow extends Window {
  headingsSeen: string[];
}

/**
 * Opens a page in a new browser and notes each main heading the app draws, frame by frame, with an
 * empty text for a frame without one after the first.
 */
async function openAndNote(browser: Browser, locale: string, path: string): Promise<Page> {
  const page = await (await browser.newContext({ locale })).newPage();
  await page.addInitScript(() => {
    const seen: string[] = [];
    Object.assign(window, { headingsSeen: seen });
    const look = () => {
      // The words the server wrote for search engines sit in #root itself, never in the app's <div>.
      const heading = document.querySelector('#root > div h1')?.textContent.trim() ?? '';
      if (heading !== (seen.at(-1) ?? '')) seen.push(heading);
      requestAnimationFrame(look);
    };
    requestAnimationFrame(look);
  });
  await page.goto(path);
  await expect(page.getByRole('main').getByRole('heading', { level: 1 })).toBeVisible();
  // The account, the open languages and the browser's language are all read by now.
  await page.waitForLoadState('networkidle');
  return page;
}

/** The headings the page has shown so far. */
function headingsSeen(page: Page): Promise<string[]> {
  return page.evaluate(() => (window as unknown as NotedWindow).headingsSeen);
}

test.describe('a first visit in an open language (S1-E18-27)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(() => openReleasedLanguages());
  test.afterAll(() => closeReleasedLanguages());

  for (const [locale, path, address] of [
    ['de-DE', '/', '/de'],
    ['sv-SE', '/help', '/sv/help'],
    ['no', '/discover', '/nb/discover'],
    ['en-GB', '/', '/'],
  ] as const) {
    test(`${path} shows one heading, in its own language, for ${locale}`, async ({ browser }) => {
      const page = await openAndNote(browser, locale, path);
      await expect(page).toHaveURL(new RegExp(`:\\d+${address}$`));
      await expect(page.locator('html')).toHaveAttribute('lang', address.split('/')[1] || 'en');
      // One heading only: no English before it, and no empty moment after it.
      expect(await headingsSeen(page)).toHaveLength(1);
      // A first visit is not a choice: nothing is saved.
      const saved = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
      expect(saved).toBeNull();
      await page.context().close();
    });
  }

  test('the page brings its answers in the language of the browser', async ({ browser }) => {
    const page = await (await browser.newContext({ locale: 'de-DE' })).newPage();
    const askedInEnglish: string[] = [];
    page.on('request', (request) => {
      if (request.postData()?.includes('"wanted_language":"en"'))
        askedInEnglish.push(request.url());
    });
    await page.goto('/');
    const brought = await page.locator('#start-data').textContent();
    expect((JSON.parse(brought ?? '{}') as { language?: string }).language).toBe('de');
    await page.waitForLoadState('networkidle');
    expect(askedInEnglish).toEqual([]);
    await page.context().close();
  });

  test('a language saved before wins over the browser', async ({ browser }) => {
    const context = await browser.newContext({ locale: 'de-DE' });
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const page = await context.newPage();
    await page.goto('/');
    await page.waitForLoadState('networkidle');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page).toHaveURL(/:\d+\/$/);
    await context.close();
  });

  // Log in brings no answers, so the app learns only later that German is closed.
  for (const path of ['/', '/sign-in']) {
    test(`${path} is in English for a language staff closed`, async ({ browser }) => {
      closeReleasedLanguages();
      const page = await openAndNote(browser, 'de-DE', path);
      await expect(page.locator('html')).toHaveAttribute('lang', 'en');
      await expect(page).toHaveURL(new RegExp(`:\\d+${path}$`));
      await page.context().close();
    });
  }
});
