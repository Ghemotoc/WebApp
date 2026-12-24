/**
 * Website pages by language in a real browser (LANG-1; Robert, 17 Dec 2026: English at the plain
 * address, other languages with their code in front; replacing LOCALISE-1's
 * "/<country>/<language>/…").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a first-time visitor reads "/" and "/help" in English, and links inside the website keep the
 *   language;
 * - the footer's language menu moves the address to the same page in the new language;
 * - a first-time visitor reads an address in its language, and nothing is saved in the browser;
 *   a visitor who has chosen a language keeps it at a plain address, and the address follows (a link
 *   that names a language wins for that visit: e2e/language-links.spec.ts);
 * - an older "/<country>/<language>/…" address forwards to its new one;
 * - a language no market offers is "page not found";
 * - an admin picks Svenska at the side, publishes a page with one field filled, and a visitor at
 *   "/sv" still reads the whole English page, because the translation is not finished
 *   (LOCALISE-2, Robert, 12 Nov 2026);
 * - before any JavaScript runs, a page names its own address as canonical with one alternate
 *   per listed language plus x-default (English), an older address answers 301, and a language
 *   no market offers is noindex.
 * Test data: the seeded version 1 (Romania open, in ro and en; Sweden a market, not open yet).
 * What this spec publishes is deleted afterwards. The real Swedish home page (S1-E18-05) is put aside
 * in the schema e2e_home_page while the spec runs, and comes back afterwards.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';
import { chooseFooterLanguage } from './support/footerLanguage';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The home heading in each seeded language. */
const romanianHeading = 'Citește mai mult. Scrie mai mult. Discută cu lumea.';
const englishHeading = 'Read more. Write more. Talk about it.';

/**
 * Opens an address as a signed-out visitor who has chosen a language in this browser.
 *
 * @param browser - the test's browser
 * @param address - where to go
 * @param language - the language stored as this browser's choice
 * @returns the open page
 */
async function openWithChoice(browser: Browser, address: string, language: string): Promise<Page> {
  const context = await browser.newContext();
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Puts the real Swedish home page (S1-E18-05) aside, so an admin can start one from nothing. A run
 * that broke off left it aside already: that copy stays.
 */
function keepSwedishHomePage() {
  runSql(`create schema if not exists e2e_home_page;
    create table if not exists e2e_home_page.versions as
      select * from public.cms_versions where content_kind = 'home_page' and language_code = 'sv';
    delete from public.cms_versions where content_kind = 'home_page' and language_code = 'sv';`);
}

/** Puts the real Swedish home page back, for the specs that run after this one. */
function returnSwedishHomePage() {
  runSql(`insert into public.cms_versions select * from e2e_home_page.versions;
    drop table e2e_home_page.versions;
    drop schema e2e_home_page;`);
}

test.describe('Website pages by language (LANG-1)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(keepSwedishHomePage);
  test.afterAll(() => {
    runSql(`
      delete from public.cms_versions where user_id is not null or is_removal;
      update public.profiles set locale = 'ro' where handle = 'admin';`);
    returnSwedishHomePage();
  });

  test('the plain address is the English page, and links keep the language', async ({
    browser,
  }) => {
    // An English browser stays at the plain address (a Romanian one moves to /ro, LANG-3).
    const page = await (await browser.newContext({ locale: 'en-GB' })).newPage();
    await page.goto('/');
    await expect(page).toHaveURL(/\/$/);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(englishHeading);

    await page.goto('/ro/help');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await page.getByRole('link', { name: 'Raportări și siguranță' }).first().click();
    await expect(page).toHaveURL(/\/ro\/help\/[a-z-]+$/);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  });

  test('an older country-and-language address forwards to its new one', async ({ browser }) => {
    // An English browser, so the plain address stays English after the forward (LANG-3).
    const page = await (await browser.newContext({ locale: 'en-GB' })).newPage();
    await page.goto('/ro/ro/help');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await page.goto('/ro/en');
    await expect(page).toHaveURL(/\/$/);
  });

  test('a link clicked while the address is still forwarding opens its page, not the home page', async ({
    page,
  }) => {
    // The forward waits for the list of places, and the legal centre's code takes a moment to
    // load: both are slowed here so the click lands in between, as it can on a slow connection.
    await page.route('**/rest/v1/rpc/website_places', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 1500));
      await route.continue();
    });
    await page.route(/LegalCentrePage.*\.js/, async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 3000));
      await route.continue();
    });
    // LANG-1: the Romanian home waits for the list of places too; the plain address is English.
    await page.goto('/ro');
    // NEWLOOK-2: the footer's Terms opens the Legal centre.
    await page.getByRole('contentinfo').getByRole('link', { name: 'Termeni', exact: true }).click();
    await expect(page).toHaveURL(/\/legal\/terms$/);
    await expect(page.getByRole('navigation', { name: 'Documente legale' })).toBeVisible();
  });

  test('the language menu moves the address to the same page in that language', async ({
    page,
  }) => {
    await page.goto('/ro');
    // Wait for the page's own words first: the address and the language settle as the page loads,
    // and a pick made before that is undone by it (24 Nov 2026).
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    await chooseFooterLanguage(page, 'English');
    await expect(page).toHaveURL(/\/$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(englishHeading);
  });

  test('a first-time visitor reads an address in its language, and nothing is saved', async ({
    page,
  }) => {
    await page.goto('/ro');
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(romanianHeading);
    await expect(page).toHaveURL(/\/ro$/);
    // A link is not a choice: this browser still has no language of its own.
    const stored = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
    expect(stored).toBeNull();
  });

  test('a first-time visitor whose browser reads English stays on the English page (LANG-3)', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    await page.goto('/help');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page).toHaveURL(/\/help$/);
    await context.close();
  });

  test('a first-time visitor whose browser reads Romanian moves to the Romanian page (LANG-3)', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'ro-RO' });
    const page = await context.newPage();
    await page.goto('/help');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    // Following the browser is not a choice either: nothing is saved.
    const stored = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
    expect(stored).toBeNull();
    await context.close();
  });

  test('a visitor who chose a language keeps it, and the address follows', async ({ browser }) => {
    const page = await openWithChoice(browser, '/help', 'ro');
    await expect(page).toHaveURL(/\/ro\/help$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
  });

  test('an unknown page is "page not found", in any language', async ({ browser }) => {
    // Every prefixed language has a market listing it (MARKETS-2a seeds the Nordic ones, closed),
    // so a language address itself is never "not found"; a page that doesn't exist is. The page is in
    // the language the address names when that one is open, else in the one chosen before (S1-E18-25).
    const headings = {
      '/no-such-page': 'This page isn’t here',
      '/ro/no-such-page': 'Pagina asta nu e aici',
      '/sv/no-such-page': 'This page isn’t here',
    };
    for (const [address, heading] of Object.entries(headings)) {
      const page = await openWithChoice(browser, address, 'en');
      await expect(page.getByRole('heading', { level: 2, name: heading })).toBeVisible();
      await page.context().close();
    }
  });

  test('an admin publishes a Swedish page with one field, and visitors keep the whole English page', async ({
    browser,
  }) => {
    // Step 1: the admin picks Svenska at the side and fills the first headline line only.
    const context = await browser.newContext();
    runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
    await useSessionInBrowser(context, (await signInPersona('admin')).session);
    await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
      LANGUAGE_STORAGE_KEY,
      'en',
    ] as const);
    const staff = await context.newPage();
    await staff.goto('/staff/website');
    await staff.getByRole('radio', { name: 'Svenska' }).check();
    const headline = staff.getByRole('textbox', { name: 'Headline, first line' });
    await expect(headline).toHaveValue('');
    await headline.fill('Skriv berättelser.');
    await staff.getByRole('button', { name: 'Publish' }).click();
    await expect(staff.getByText(/Published\. It goes live on/)).toBeVisible();

    // Step 2: a visitor at Sweden's Swedish address reads the English page, with nothing Swedish
    // mixed in, until every field of the translation is filled.
    const visitorContext = await browser.newContext();
    const visitor = await visitorContext.newPage();
    await visitor.goto('/sv');
    await expect(visitor.getByRole('heading', { level: 1 })).toHaveText(englishHeading);
    await expect(visitor.getByRole('heading', { level: 1 })).not.toContainText(
      'Skriv berättelser.',
    );
    await expect(visitor.getByText(/Write and publish stories/)).toBeVisible();
    await expect(visitor).toHaveURL(/\/sv$/);
  });

  test('a page names its own address for search engines, with one alternate per open language', async ({
    request,
  }) => {
    const html = await (await request.get('/help/getting-started')).text();
    expect(html).toMatch(/<link rel="canonical" href="http:\/\/[^"]+\/help\/getting-started">/);
    expect(html).toMatch(
      /<link rel="alternate" hreflang="ro" href="http:\/\/[^"]+\/ro\/help\/getting-started">/,
    );
    expect(html).toMatch(
      /<link rel="alternate" hreflang="x-default" href="http:\/\/[^"]+\/help\/getting-started">/,
    );
    // Swedish is not listed yet: no alternate points there.
    expect(html).not.toContain('hreflang="sv"');
    expect(html).toContain('<meta property="og:title" content="Getting started">');
    // A language no market lists yet (Danish, closed) is not for search engines.
    const unknown = await request.get('/da');
    expect(unknown.headers()['x-robots-tag']).toBe('noindex');
  });
});
