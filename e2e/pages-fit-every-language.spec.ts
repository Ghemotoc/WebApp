/**
 * Pages that were wider than a phone in one language only (story S1-E18-37), found in the quality
 * check of 25 Dec 2026.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, at 390 px and in the language that broke each page:
 * - the story settings (German, Spanish, French), the Hub's Home and a forum (German) and the
 *   Storyline (Norwegian, Danish) don't scroll sideways;
 * - in the four languages whose word for the Inbox was too long, the phone header stays one line.
 * Test data: the seed story "Stația meteo" of adult_writer; the writer's language is put back.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

const settings = '/write/s/statia-meteo-seed01/settings';
const storyline = '/plan/s/statia-meteo-seed01/storyline';

/** Each page with the language that made it wider than the screen. */
const widePages = [
  { language: 'de', address: settings },
  { language: 'es', address: settings },
  { language: 'fr', address: settings },
  { language: 'de', address: '/hub' },
  { language: 'de', address: '/forums/writing-craft' },
  { language: 'nb', address: storyline },
  { language: 'da', address: storyline },
];

/** Opens a page on a phone as adult_writer, in one language. */
async function openOnPhone(browser: Browser, address: string, language: string): Promise<Page> {
  runSql(`update public.profiles set locale = '${language}' where handle = 'adult_writer';`);
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript(
    ([key, code]) => localStorage.setItem(key ?? '', code ?? ''),
    [LANGUAGE_STORAGE_KEY, language],
  );
  const page = await context.newPage();
  await page.goto(address);
  // The page's own heading is there and the language's texts have arrived.
  await expect(page.locator('html')).toHaveAttribute('lang', language);
  await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
  return page;
}

test.describe('pages fit a phone in every language (S1-E18-37)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(openReleasedLanguages);
  test.afterAll(() => {
    closeReleasedLanguages();
    runSql(`update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  });

  for (const { language, address } of widePages) {
    test(`${address} does not scroll sideways in ${language}`, async ({ browser }) => {
      const page = await openOnPhone(browser, address, language);
      await page.waitForLoadState('networkidle');
      const width = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(width, await elementsPastTheEdge(page)).toBeLessThanOrEqual(390);
    });
  }

  for (const language of ['fr', 'es', 'it', 'pt']) {
    test(`the phone header is one line in ${language}`, async ({ browser }) => {
      const page = await openOnPhone(browser, '/write', language);
      const inbox = page.getByRole('banner').locator('a[href="/inbox"]');
      const account = page.getByRole('banner').getByRole('button').last();
      const inboxBox = await inbox.boundingBox();
      const accountBox = await account.boundingBox();
      expect(inboxBox?.height).toBeLessThanOrEqual(44);
      expect(accountBox?.y).toBe(inboxBox?.y);
    });
  }
});
