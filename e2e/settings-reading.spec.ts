/**
 * Settings › Reading in a real browser (bundle READSET-1, board J34-SettingsReading; Robert,
 * 28 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - Reading sits after Appearance in the settings list, and /settings#reading opens it with How
 *   chapters look, Reader layout, Reading days and Offline reading;
 * - Paper and Typeface change the preview at once and are kept on the account, the same row Aa
 *   in the reader reads and writes (reading_settings);
 * - Reader layout shows what the reader last chose (Hidden after the reader hid the side panel),
 *   and is left out on a phone, which has no side panel;
 * - Reading days: turned on here, the target and the reminder save when a field is left or the
 *   switch is pressed, and "Turn off and delete the minutes" asks first, then deletes them;
 * - axe at 390, 768 and 1440 px, light and night, ro and en.
 * Test data: the blocker persona, whose reading settings and reading days no other spec uses;
 * both are removed at the start and the end.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const readerId = '00000000-0000-4000-8000-000000000015';

/** Removes the persona's reading settings and reading days. */
function cleanUp() {
  runSql(`delete from public.reading_settings where user_id = '${readerId}';
    delete from public.reading_minutes where user_id = '${readerId}';
    delete from public.reading_habits where user_id = '${readerId}';
    update public.profiles set locale = 'ro' where id = '${readerId}';`);
}

/** One column of the persona's reading settings, or "" while there is no row. */
function savedSetting(column: string): string {
  return runSql(
    `select ${column}::text from public.reading_settings where user_id = '${readerId}';`,
  ).trim();
}

/** The persona's reading days as "target reminders time", or "" while they are off. */
function savedReadingDays(): string {
  return runSql(`select coalesce(daily_target_minutes::text, '-') || ' ' || reminders_on || ' '
      || coalesce(to_char(reminder_time, 'HH24:MI'), '-')
    from public.reading_habits where user_id = '${readerId}';`).trim();
}

/**
 * Opens Settings › Reading as the persona, in English, at a width.
 *
 * @param width - the window's width in px
 * @returns the page
 */
async function openReadingSettings(browser: Browser, width = 1440) {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('blocker')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/settings#reading');
  await expect(page.getByRole('heading', { name: 'How chapters look' })).toBeVisible();
  return page;
}

/**
 * Picks a choice in a row of choices by pressing its label, as a person does; the radio button
 * itself is drawn under the label.
 *
 * @param page - the open page
 * @param name - the choice's words
 */
async function pick(page: Page, name: string) {
  await page
    .locator('label[data-segment]')
    .filter({ hasText: new RegExp(`^${name}$`) })
    .click();
  await expect(page.getByRole('radio', { name })).toBeChecked();
}

test.describe('Settings › Reading (READSET-1)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    // The account's language wins over the browser's, so the persona reads English here.
    runSql(`update public.profiles set locale = 'en' where id = '${readerId}';`);
  });
  test.afterAll(cleanUp);

  test('Reading and look holds the theme and the four sections', async ({ browser }) => {
    const page = await openReadingSettings(browser);
    const menu = page.getByRole('navigation', { name: 'Settings sections' });
    // The theme sits first in Reading and look (board J05; NEWLOOK-12a).
    await expect(menu.getByRole('link', { name: 'Reading and look' })).toHaveAttribute(
      'aria-current',
      'true',
    );
    await expect(page.locator('#appearance')).toBeVisible();
    for (const heading of ['Reader layout', 'Reading days', 'Offline reading']) {
      await expect(page.getByRole('heading', { name: heading })).toBeVisible();
    }
    // Night mode is not repeated here: it lives in Appearance and in Aa.
    await expect(page.getByRole('switch', { name: 'Night mode' })).toHaveCount(0);
    await page.context().close();
  });

  test('Paper and Typeface change the preview and are kept on the account', async ({ browser }) => {
    const page = await openReadingSettings(browser);
    const preview = page.getByTestId('reading-preview');
    await pick(page, 'Grey');
    await expect(preview).toHaveClass(/tmc-reading-page--grey/);
    await pick(page, 'Inter');
    await expect(preview.locator('p')).toHaveCSS('font-family', /Inter/);
    // The save waits for the changes to stop, then writes the row Aa reads.
    await expect.poll(() => savedSetting('paper')).toBe('grey');
    await expect.poll(() => savedSetting('font')).toBe('sans');
    await page.context().close();
  });

  test('Reader layout shows the reader’s last choice and is left out on a phone', async ({
    browser,
  }) => {
    // The reader hid the side panel last; the setting shows Hidden.
    runSql(`update public.reading_settings set side_panel = false where user_id = '${readerId}';`);
    const page = await openReadingSettings(browser);
    await expect(page.getByRole('radio', { name: 'Hidden' })).toBeChecked();
    await pick(page, 'Shown');
    await expect.poll(() => savedSetting('side_panel')).toBe('true');
    await page.context().close();
    const phone = await openReadingSettings(browser, 390);
    await expect(phone.getByRole('heading', { name: 'Reader layout' })).toBeHidden();
    await phone.context().close();
  });

  test('reading days are turned on, saved field by field, and turned off after asking', async ({
    browser,
  }) => {
    const page = await openReadingSettings(browser);
    await page.getByRole('button', { name: 'Turn it on' }).click();
    // The target saves when the field is left.
    await page.getByLabel('Daily target, in minutes').fill('20');
    await page.getByLabel('Time').fill('19:30');
    await page.getByLabel('Time').blur();
    await expect.poll(savedReadingDays).toBe('20 false 19:30');
    // The reminder saves when the switch is pressed.
    await page.getByRole('switch', { name: 'Remind me if I haven’t reached it' }).click();
    await expect.poll(savedReadingDays).toBe('20 true 19:30');
    await expect(page.getByRole('status').filter({ hasText: 'Saved.' })).toBeVisible();
    // Turning off asks first, then deletes the target, the reminder and the minutes.
    await page.getByRole('button', { name: 'Turn off and delete the minutes' }).click();
    await page.getByRole('button', { name: 'Yes, turn it off' }).click();
    await expect(page.getByRole('button', { name: 'Turn it on' })).toBeVisible();
    expect(savedReadingDays()).toBe('');
    await page.context().close();
  });

  for (const view of everyView(['/settings#reading'])) {
    test(`axe: Settings › Reading at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${readerId}';`);
      await useSessionInBrowser(page.context(), (await signInPersona('blocker')).session);
      await checkScreen(page, view);
      await expect(page.getByTestId('reading-preview')).toBeVisible();
    });
  }
});
