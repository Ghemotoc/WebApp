/**
 * The interface language in a real browser (story S1-E1-04).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (the "e2e" job, which starts the
 * local Supabase first). The signed-in tests use the seed persona adult_writer.
 * What it proves:
 * - the plain address opens in English, and Romanian is one choice away, at /ro (LANG-1, Robert,
 *   17 Dec 2026; replaces "opens in Romanian for everyone", 17 Oct 2026, 11:48);
 * - the footer's Language menu switches the language, and this browser remembers it;
 * - a visitor's top bar shows the language from 1024 px (NEWLOOK-2, board A02), the phone header
 *   none;
 * - a signed-in person's choice in Settings is saved to the account and opens on a second device;
 * - an account language that arrives late never cancels a page the person has just opened, and a
 *   person who stays on Home still gets Home in that language (S1-E18-43);
 * - nothing scrolls sideways at 390, 768 and 1440 px (CLAUDE.md rule 21).
 */
import type { Page } from '@playwright/test';

import { expect, test } from './support/test';
import {
  chooseFooterLanguage,
  expectFooterLanguage,
  footerLanguageButton,
} from './support/footerLanguage';

import { signInPersona, useSessionInBrowser } from './support/personas';

/** The home heading in each language. */
const romanianHeading = 'Citește mai mult. Scrie mai mult. Discută cu lumea.';
const englishHeading = 'Read more. Write more. Talk about it.';

/**
 * Holds back every request whose address matches, until the returned function is called.
 *
 * @param page - the page whose requests wait
 * @param address - which requests wait
 * @returns a function that lets them all go on
 */
async function holdRequests(page: Page, address: RegExp): Promise<() => void> {
  let letGo = () => {};
  const released = new Promise<void>((resolve) => {
    letGo = resolve;
  });
  await page.route(address, async (route) => {
    await released;
    await route.continue();
  });
  return () => letGo();
}

test.describe('a browser set to English', () => {
  test.use({ locale: 'en-GB' });

  test('opens in English at the plain address, with Romanian one choice away in the footer', async ({
    page,
  }) => {
    await page.goto('/');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(englishHeading);

    await chooseFooterLanguage(page, 'Română');

    await expect(page).toHaveURL(/\/ro$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(romanianHeading);
    await expectFooterLanguage(page, 'Română');
  });
});

test('this browser remembers the language chosen in the footer', async ({ page }) => {
  await page.goto('/');
  await chooseFooterLanguage(page, 'English');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText(englishHeading);

  await page.reload();

  await expect(page.getByRole('heading', { level: 1 })).toHaveText(englishHeading);
  await chooseFooterLanguage(page, 'Română');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText(romanianHeading);
});

for (const width of [390, 768, 1440]) {
  test(`the footer's Language menu fits and nothing scrolls sideways at ${width} px`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height: 900 });
    await page.goto('/');

    // The footer has the Language button at every width; a visitor's top bar shows the language
    // too from 1024 px (NEWLOOK-2, board A02), the phone header never.
    await expect(footerLanguageButton(page)).toBeVisible();
    await expect(page.getByRole('banner').getByRole('button', { name: /^Limbă:/ })).toHaveCount(
      width >= 1024 ? 1 : 0,
    );
    const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    expect(pageWidth).toBeLessThanOrEqual(width);
  });
}

test.describe('a signed-in person', () => {
  // These tests change adult_writer's saved language, so they run one after another.
  test.describe.configure({ mode: 'serial' });

  test.afterEach(async () => {
    // Put adult_writer back on Romanian, so every other test starts from the seed state.
    const { client } = await signInPersona('adult_writer');
    const { error } = await client.rpc('set_my_locale', { new_locale: 'ro' });
    expect(error).toBeNull();
  });

  test('switches to English in Settings on one device and sees English on a second device', async ({
    browser,
  }) => {
    // Device 1: signed in as adult_writer, Settings opens in Romanian (the account's language).
    const firstDevice = await browser.newContext();
    await useSessionInBrowser(firstDevice, (await signInPersona('adult_writer')).session);
    const firstPage = await firstDevice.newPage();
    await firstPage.goto('/settings#language');
    const panel = firstPage.getByRole('region', { name: 'Limbă' });
    await expect(panel.getByRole('radio', { name: 'Română' })).toBeChecked();

    // The Language panel's radio buttons (bundle FIX-3) save to the account.
    await panel.getByText('English', { exact: true }).click();
    await expect(firstPage.getByRole('region', { name: 'Language', exact: true })).toContainText(
      'Language saved to the account.',
    );

    // Device 2: a fresh browser with nothing remembered, signed in again as the same persona.
    const secondDevice = await browser.newContext();
    await useSessionInBrowser(secondDevice, (await signInPersona('adult_writer')).session);
    const secondPage = await secondDevice.newPage();
    // A member skips the website home for the Writers' hub (TRIAL-WALL); the footer shows the language.
    await secondPage.goto('/');

    await expectFooterLanguage(secondPage, 'English');

    await firstDevice.close();
    await secondDevice.close();
  });

  test('a late account language never cancels the page the person has just opened', async ({
    browser,
  }) => {
    // The account is in English; the browser prefers Romanian, so Home first opens at /ro.
    const { client, session } = await signInPersona('adult_writer');
    expect((await client.rpc('set_my_locale', { new_locale: 'en' })).error).toBeNull();
    const context = await browser.newContext({ locale: 'ro-RO' });
    await useSessionInBrowser(context, session);
    const page = await context.newPage();
    const sendAccountLanguage = await holdRequests(page, /\/rest\/v1\/profiles\?select=locale/);
    const sendSettingsPage = await holdRequests(page, /\/assets\/SettingsPage-.*\.js/);
    await page.goto('/');
    await expect(page).toHaveURL(/\/ro$/);

    // Settings is opened, and while its page is on the way the account's language arrives.
    await page.getByRole('button', { name: /^Cont și setări/ }).click();
    await page.getByRole('link', { name: 'Setări', exact: true }).click();
    sendAccountLanguage();
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');

    // Settings still opens, in English, instead of Home again.
    sendSettingsPage();
    await expect(page.getByRole('heading', { level: 1, name: 'Settings' })).toBeVisible();
    await expect(page).toHaveURL(/\/settings$/);
    await context.close();
  });

  test('a late account language still moves Home to its address when no page is opening', async ({
    browser,
  }) => {
    const { client, session } = await signInPersona('adult_writer');
    expect((await client.rpc('set_my_locale', { new_locale: 'en' })).error).toBeNull();
    const context = await browser.newContext({ locale: 'ro-RO' });
    await useSessionInBrowser(context, session);
    const page = await context.newPage();
    const sendAccountLanguage = await holdRequests(page, /\/rest\/v1\/profiles\?select=locale/);
    await page.goto('/');
    await expect(page).toHaveURL(/\/ro$/);

    // Nothing else is opened, so Home takes the account's language and its address: "/".
    sendAccountLanguage();
    await expect(page).toHaveURL(/:\d+\/$/);
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    await expect(page.getByRole('button', { name: /^Account and settings/ })).toBeVisible();
    await context.close();
  });
});
