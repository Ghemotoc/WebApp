/**
 * End-to-end: Help in six groups, and the two things staff choose there (S1-E20-04).
 * What it proves:
 * - a visitor sees the six groups in their order, each page as a row of at least 44 px;
 * - the yellow note stays away until staff pick three pages, then shows them in every language;
 * - staff move a page to another group in one language and it moves in every language;
 * - the page with its note passes axe and the look rules on a phone, a tablet and a computer.
 * Personas: admin, and a visitor. Needs the seed. It puts the groups and the note back at the end.
 */
import { type Browser, type Page } from '@playwright/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** Empties the note and puts the moved page back. */
function putBack(): void {
  runSql(`
    update public.help_page_places set note_place = null where note_place is not null;
    update public.help_page_places set group_key = 'account', place = 4
      where entry_key = 'how-to-block-someone';
    update public.profiles set locale = 'ro' where handle = 'admin';`);
}

/** Opens Website › Help as an admin, in English. */
async function openStaffHelp(browser: Browser): Promise<Page> {
  const context = await browser.newContext();
  runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
  await useSessionInBrowser(context, (await signInPersona('admin')).session);
  const page = await context.newPage();
  await page.goto('/staff/website/help');
  return page;
}

test.describe('Help in six groups (S1-E20-04)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(putBack);
  test.afterAll(putBack);
  test.beforeEach(async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  });

  test('a visitor sees six groups in order, with rows that are easy to press', async ({ page }) => {
    await page.goto('/help');
    const groups = page.getByRole('main').locator('li > section');
    await expect(groups.locator('h2')).toHaveText([
      'Start here',
      'Account',
      'Read',
      'Write',
      'Together',
      'Safety and rules',
    ]);
    for (const row of await groups.getByRole('link').all()) {
      expect((await row.boundingBox())?.height ?? 0).toBeGreaterThanOrEqual(44);
    }
    await expect(page.getByRole('region', { name: 'Asked most this week' })).toHaveCount(0);
    const stillStuck = page.getByRole('region', { name: 'Still stuck?' });
    await expect(stillStuck.getByRole('link', { name: 'Contact us' })).toBeVisible();
    await expect(stillStuck.getByRole('link', { name: /Community guidelines/ })).toHaveAttribute(
      'href',
      '/legal/guidelines',
    );
  });

  test('staff pick three pages and the note shows them in every language', async ({
    browser,
    page,
  }) => {
    const staff = await openStaffHelp(browser);
    await staff.getByLabel('Page 1').selectOption('how-to-schedule-chapters');
    await expect(staff.getByRole('button', { name: 'Save the note' })).toBeDisabled();
    await staff.getByLabel('Page 2').selectOption('join-as-a-teenager');
    await staff.getByLabel('Page 3').selectOption('how-to-log-in');
    await staff.getByRole('button', { name: 'Save the note' }).click();
    await expect(staff.getByText('Note saved.')).toBeVisible();

    for (const [address, name] of [
      ['/help', 'Asked most this week'],
      ['/ro/help', 'Întrebările săptămânii'],
    ] as const) {
      await page.goto(address);
      const links = page.getByRole('region', { name }).getByRole('link');
      await expect(links).toHaveCount(3);
      const prefix = address === '/help' ? '/help' : '/ro/help';
      await expect(links.first()).toHaveAttribute('href', `${prefix}/how-to-schedule-chapters`);
    }
  });

  test('staff move a page to another group and it moves in every language', async ({
    browser,
    page,
  }) => {
    const staff = await openStaffHelp(browser);
    await staff.getByRole('button', { name: 'Edit Block someone' }).click();
    await expect(staff.getByLabel('Group')).toHaveValue('account');
    await staff.getByLabel('Group').selectOption('Safety and rules');
    await expect(staff.getByText('Group saved.')).toBeVisible();
    for (const address of ['/help', '/ro/help']) {
      await page.goto(address);
      const safety = page.getByRole('main').locator('li > section').nth(5);
      await expect(safety.locator('a[href$="/help/how-to-block-someone"]')).toBeVisible();
    }
  });

  for (const view of everyView(['/help', '/staff/website/help'])) {
    test(`axe: ${view.address} with the note at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      if (view.address.startsWith('/staff')) {
        await useSessionInBrowser(page.context(), (await signInPersona('admin')).session);
      }
      await checkScreen(page, view);
    });
  }

  test('the page with the note keeps the look rules by day and at night', async ({ page }) => {
    await page.goto('/help');
    await expect(page.getByRole('region', { name: 'Asked most this week' })).toBeVisible();
    await expectLookRules(page);
    await page.evaluate((key) => localStorage.setItem(key, 'night'), THEME_STORAGE_KEY);
    await page.reload();
    await expect(page.getByRole('region', { name: 'Asked most this week' })).toBeVisible();
    await expectLookRules(page);
  });
});
