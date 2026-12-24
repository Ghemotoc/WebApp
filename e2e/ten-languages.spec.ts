/**
 * The site in a language after English and Romanian, in a real browser (story S1-E18-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor whose browser is set to Mexican Spanish reads in English while Spanish is closed and
 *   in Spanish once it is open;
 * - an admin writes a Spanish text on the staff site and that visitor sees it, with the
 *   Spanish of the locale file for the rest (S1-E18-10);
 * - the staff page with the Spanish text open passes axe, by day and at night.
 * Test data: seed personas only. Spanish is opened by SQL and closed again afterwards; the text this
 * spec saves is deleted. The workers run one at a time, so no other spec sees Spanish open.
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** Opens the Contact page as a first-time visitor from Mexico. */
async function visitFromMexico(browser: Browser): Promise<Page> {
  const context = await browser.newContext({ locale: 'es-MX' });
  const page = await context.newPage();
  await page.goto('/contact');
  return page;
}

/** Opens one text on the staff site and picks Spanish beside Romanian and English. */
async function openSpanishText(page: Page): Promise<void> {
  await page.getByRole('searchbox', { name: 'Find a text' }).fill('common:nav.help');
  await page.getByRole('button', { name: 'Edit common:nav.help' }).click();
  await page.getByRole('combobox', { name: 'Another language' }).selectOption('es');
}

test.describe('A language after English and Romanian (S1-E18-01)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(async ({ context }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  });
  test.afterAll(() => {
    runSql(`
      update public.languages set status = 'closed' where code = 'es';
      delete from public.interface_text_overrides;
      update public.profiles set locale = 'ro' where handle = 'admin';`);
  });

  test('a Spanish browser reads in English while Spanish is closed', async ({ browser }) => {
    const visitor = await visitFromMexico(browser);

    await expect(visitor.locator('html')).toHaveAttribute('lang', 'en');
  });

  test('an admin writes a Spanish text and a visitor from Mexico reads it', async ({
    browser,
    page,
  }) => {
    runSql(`update public.languages set status = 'open' where code = 'es';`);
    await useSessionInBrowser(page.context(), (await signInPersona('admin')).session);
    await page.goto('/staff/website/interface-text');
    await openSpanishText(page);

    // The text starts from the Spanish one in the locale file (S1-E18-10), which readers see.
    const spanish = page.getByRole('region', { name: 'Español' });
    const text = spanish.getByRole('textbox', { name: 'Text in Español' });
    await expect(text).toHaveValue('Ayuda');
    await text.fill('Ayuda y preguntas');
    await spanish.getByRole('button', { name: 'Publish' }).click();
    await expect(spanish.getByText(/Published\. It goes live on/)).toBeVisible();

    const visitor = await visitFromMexico(browser);
    await expect(visitor.locator('html')).toHaveAttribute('lang', 'es');
    const footer = visitor.getByRole('contentinfo');
    await expect(
      footer.getByRole('link', { name: 'Ayuda y preguntas', exact: true }),
    ).toBeVisible();
    // Everything else reads in Spanish too, never as a raw key.
    await expect(footer.getByRole('button', { name: 'Idioma', exact: true })).toBeVisible();
    await expect(visitor.getByText(/^[a-z]+(\.[a-zA-Z]+)+$/)).toHaveCount(0);
  });

  for (const [width, theme] of [
    [390, 'night'],
    [1440, 'light'],
  ] as const) {
    test(`axe: a text open in Spanish at ${width} px, ${theme}`, async ({ page }) => {
      await useSessionInBrowser(page.context(), (await signInPersona('admin')).session);
      const address = '/staff/website/interface-text';
      await checkScreen(page, { address, width, theme, language: 'en' }, () =>
        openSpanishText(page),
      );
    });
  }

  test('email texts offer no other language until the emails are translated', async ({ page }) => {
    await useSessionInBrowser(page.context(), (await signInPersona('admin')).session);
    await page.goto('/staff/website/emails');
    await page.getByRole('searchbox', { name: 'Find a text' }).fill('confirmation.body');
    await page.getByRole('button', { name: 'Edit email:confirmation.body' }).click();

    await expect(page.getByRole('region', { name: 'English' })).toBeVisible();
    await expect(page.getByRole('combobox', { name: 'Another language' })).toHaveCount(0);
  });
});
