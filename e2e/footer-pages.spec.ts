/**
 * The footer's "About the apps" and "For partners" in a real browser (Robert, 25 Nov 2026,
 * 09:50 UTC: no widget missing between the canvas and the live site, and editable from the back
 * end).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor opens "About the apps" from the footer and reads the page staff write at /c/apps;
 * - "For partners" opens /c/partners, whose last button leads to Contact us;
 * - "About us" (bundle ABOUT-1) opens /c/about through /about, with the brand name filled in and
 *   a last button to Contact us;
 * - every page passes axe at 390, 768 and 1440 px, light and night, ro and en.
 * Test data: the pages the migrations seed; nothing is written.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';

/**
 * Opens the home page in English, signed out.
 *
 * @param page - the browser page
 */
async function openHomeInEnglish(page: Page): Promise<void> {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto('/');
}

test.describe('footer pages', () => {
  // NEWLOOK-2 (boards A01 and A02): the slim footer no longer lists About the apps or For
  // partners; both pages stay at their addresses.
  test('About the apps opens at its address', async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/apps');
    await expect(page).toHaveURL(/\/c\/apps$/);
    await expect(page.getByRole('heading', { level: 1, name: 'The apps' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });

  test('For partners opens at its address and ends with a button to Contact us', async ({
    page,
  }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/partners');
    await expect(page).toHaveURL(/\/c\/partners$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Work with us' })).toBeVisible();
    await page.getByRole('main').getByRole('link', { name: 'Contact us' }).click();
    await expect(page).toHaveURL(/\/contact$/);
  });

  test('About us opens from the footer, names the product and ends with a button to Contact us', async ({
    page,
  }) => {
    await openHomeInEnglish(page);
    await page.getByRole('contentinfo').getByRole('link', { name: 'About us' }).click();
    await expect(page).toHaveURL(/\/c\/about$/);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Every story starts tangled.' }),
    ).toBeVisible();
    // The stored {{productName}} token is filled in, never shown as it is stored.
    await expect(page.getByRole('main')).not.toContainText('{{productName}}');
    // The email button names the address in plain words, never as a Markdown link (ABOUT-5).
    const emailButton = page.getByRole('main').getByRole('link', { name: /^Write to / });
    await expect(emailButton).toHaveAttribute('href', /^mailto:[^\]()]+$/);
    await expect(emailButton).not.toContainText('mailto:');
    await page.getByRole('main').getByRole('link', { name: 'Contact us' }).click();
    await expect(page).toHaveURL(/\/contact$/);
  });

  for (const view of everyView(['/c/apps', '/c/partners', '/c/about'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
