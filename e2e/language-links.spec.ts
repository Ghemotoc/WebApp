/**
 * Links that name a language, in a real browser (S1-E18-25; Robert, 24 Dec 2026: the link for Svenska
 * opened the English page, because the browser had English saved).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "/sv", "/sv/help" and "/sv/discover" open in Swedish for a visitor who chose English before and
 *   for a member whose account is in English, and stay Swedish on the next page;
 * - so does one page of each kind that has no address in other languages, such as "/ro/class", which
 *   goes to its plain address (S1-E18-44);
 * - on the way there the page never turns English;
 * - nothing is saved: the plain address opens in the person's own language again;
 * - a language picked from the menu after such a link wins and is saved;
 * - a language staff closed gives way to the visitor's own.
 * Test data: opens the released languages and closes them again; the workers run one at a time.
 */
import type { BrowserContext, Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { chooseFooterLanguage } from './support/footerLanguage';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

/** Saves English in the browser once, as an earlier choice from the menu did. */
async function chooseEnglishBefore(context: BrowserContext) {
  await context.addInitScript((key) => {
    if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
  }, LANGUAGE_STORAGE_KEY);
}

/** Notes every language the page is switched to, from before its first script. */
async function noteLanguages(page: Page) {
  await page.addInitScript(() => {
    const seen: string[] = [];
    Object.assign(window, { languagesSeen: seen });
    new MutationObserver(() => seen.push(document.documentElement.lang)).observe(document, {
      attributes: true,
      attributeFilter: ['lang'],
      subtree: true,
    });
  });
}

/** Checks the page is Swedish, has settled, and never was English on the way. */
async function expectSwedishAllAlong(page: Page, address: RegExp) {
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  await expect(page.getByRole('contentinfo').getByRole('button', { name: 'Språk' })).toBeVisible();
  // The account, the open languages and the browser's language are all read by now.
  await page.waitForLoadState('networkidle');
  await expect(page.locator('html')).toHaveAttribute('lang', 'sv');
  await expect(page).toHaveURL(address);
  const seen = await page.evaluate(
    () => (window as unknown as { languagesSeen: string[] }).languagesSeen,
  );
  expect(seen).not.toContain('en');
}

test.describe('links that name a language (S1-E18-25)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(() => openReleasedLanguages());
  test.afterAll(() => {
    closeReleasedLanguages();
    runSql(`update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  });

  for (const path of ['/sv', '/sv/help', '/sv/discover']) {
    test(`${path} opens in Swedish for a visitor who chose English before`, async ({ browser }) => {
      const context = await browser.newContext({ locale: 'en-GB' });
      await chooseEnglishBefore(context);
      const page = await context.newPage();
      await noteLanguages(page);
      await page.goto(path);
      await expectSwedishAllAlong(page, new RegExp(`${path}$`));
      await context.close();
    });
  }

  // One page of each kind: a class, an account page, a search, a list, a story, a profile, a space
  // list and a page for members, then the ones with an address in every language.
  for (const path of [
    '/ro/class',
    '/ro/class/ABC123',
    '/ro/sign-in',
    '/ro/sign-up',
    '/ro/search?q=mare',
    '/ro/classics',
    '/ro/s/statia-meteo-seed01',
    '/ro/u/adult_writer',
    '/ro/spaces',
    '/ro/settings',
    '/ro/discover',
    '/ro/forums',
    '/ro/prompts',
    '/ro/contact',
    '/ro/legal/terms',
  ]) {
    for (const hasChosen of [false, true]) {
      const who = hasChosen
        ? 'who chose English before'
        : 'on a first visit with an English browser';
      test(`${path} opens in Romanian for a visitor ${who}`, async ({ browser }) => {
        const context = await browser.newContext({ locale: 'en-GB' });
        if (hasChosen) await chooseEnglishBefore(context);
        const page = await context.newPage();
        await noteLanguages(page);
        await page.goto(path);
        await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
        // The open languages and the browser's language are all read by now.
        await page.waitForLoadState('networkidle');
        await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
        const saved = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
        expect(saved).toBe(hasChosen ? 'en' : null);
        await context.close();
      });
    }
  }

  test('a first visit straight to /sv never turns English', async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    await noteLanguages(page);
    await page.goto('/sv');
    await expectSwedishAllAlong(page, /\/sv$/);
    await context.close();
  });

  test('the next page stays Swedish, and the plain address is English again later', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    await chooseEnglishBefore(context);
    const page = await context.newPage();
    await page.goto('/sv/help');
    await page.getByRole('main').locator('a[href^="/sv/help/"]').first().click();
    await expect(page).toHaveURL(/\/sv\/help\/[a-z0-9-]+$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'sv');
    // A later visit: the choice made before still stands.
    await page.goto('/');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page).toHaveURL(/\/$/);
    const saved = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
    expect(saved).toBe('en');
    await context.close();
  });

  test('a member whose account is in English reads the link in Swedish', async ({ browser }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
    const context = await browser.newContext({ locale: 'en-GB' });
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    await noteLanguages(page);
    await page.goto('/sv/help');
    await expectSwedishAllAlong(page, /\/sv\/help$/);
    // The account keeps its language, and a plain address opens in it.
    await page.goto('/help');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    expect(runSql(`select locale from public.profiles where handle = 'adult_writer'`)).toContain(
      'en',
    );
    await context.close();
  });

  test('a language picked from the menu wins at once and is saved', async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    await page.goto('/sv/help');
    await expect(page.locator('html')).toHaveAttribute('lang', 'sv');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await chooseFooterLanguage(page, 'Română');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    await page.goto('/help');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await context.close();
  });

  test('a closed language gives way to the one chosen before', async ({ browser }) => {
    closeReleasedLanguages();
    const context = await browser.newContext({ locale: 'en-GB' });
    await chooseEnglishBefore(context);
    const page = await context.newPage();
    await page.goto('/sv/help');
    await expect(page).toHaveURL(/\/help$/);
    await expect(page).not.toHaveURL(/\/sv\//);
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await context.close();
  });
});
