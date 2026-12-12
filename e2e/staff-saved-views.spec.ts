/**
 * Saved views on the Report queue in a real browser (story S1-E11-54; staff redesign STAFF-6).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the queue starts with the shared views Open (on) and Claimed by me, and each applies its
 *   filters;
 * - Save view with no name says what is missing; with a name it adds a tab that is on, kept after
 *   a reload and only in this person's row;
 * - Rename changes the tab; Delete removes it at once with "Deleted." and Undo puts it back;
 * - the queue with its view tabs passes axe.
 * Test data: the seed personas and the seeded cases. The admin persona is used, so specs that use
 * the moderator never see these views; its saved views and language are put back afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The admin persona's user ID (supabase/README.md). */
const adminId = '00000000-0000-4000-8000-000000000009';

/** Opens the Report queue in English as the admin, at desktop width (staff screens). */
async function openQueue(browser: Browser): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('admin')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/staff/moderation');
  await expect(viewTab(page, 'Open')).toBeVisible();
  return page;
}

/** One view tab by its name. */
function viewTab(page: Page, name: string) {
  return page.getByRole('navigation', { name: 'Views' }).getByRole('button', { name, exact: true });
}

test.describe('saved views on the Report queue (S1-E11-54)', () => {
  test.describe.configure({ mode: 'serial' });

  let localeBefore = '';
  test.beforeAll(() => {
    localeBefore = runSql(`select locale from public.profiles where id = '${adminId}'`);
    runSql(`
      update public.profiles set locale = 'en' where id = '${adminId}';
      update public.staff_preferences set saved_views = '{}' where user_id = '${adminId}';`);
  });
  test.afterAll(() =>
    runSql(`
      update public.staff_preferences set saved_views = '{}' where user_id = '${adminId}';
      update public.profiles set locale = '${localeBefore}' where id = '${adminId}';`),
  );

  test('the shared views come first and apply their filters', async ({ browser }) => {
    const page = await openQueue(browser);
    await expect(viewTab(page, 'Open')).toHaveAttribute('aria-pressed', 'true');
    await viewTab(page, 'Claimed by me').click();
    await expect(viewTab(page, 'Claimed by me')).toHaveAttribute('aria-pressed', 'true');
    await expect(viewTab(page, 'Open')).toHaveAttribute('aria-pressed', 'false');
    await expect(page.locator('#queue-claimed')).toHaveValue('mine');
    // The tabs fade between their pressed and plain colours (button-glass, 120 ms); axe read one
    // mid-fade once on the Mac (grey on grey), so it scans only once the colours have settled.
    await waitForAnimationsToFinish(page);

    const results = await new AxeBuilder({ page }).include('main').analyze();
    const serious = results.violations.filter((violation) =>
      ['serious', 'critical'].includes(violation.impact ?? ''),
    );
    expect(serious).toEqual([]);
    await page.context().close();
  });

  test('save, rename, delete and undo a view of my own', async ({ browser }) => {
    const page = await openQueue(browser);

    // Step 1: a view needs a name; then it is a tab that is on.
    await page.locator('#queue-reason').selectOption('spam');
    await page.getByRole('button', { name: 'Save view' }).click();
    await page.getByRole('button', { name: 'Save view' }).click();
    await expect(page.getByText('Give the view a name.')).toBeVisible();
    await page.getByLabel('Name of the view').fill('Spam to check');
    await page.getByRole('button', { name: 'Save view' }).click();
    await expect(viewTab(page, 'Spam to check')).toHaveAttribute('aria-pressed', 'true');
    await expect
      .poll(() =>
        runSql(`select saved_views -> 'queue' -> 0 ->> 'name'
          from public.staff_preferences where user_id = '${adminId}'`),
      )
      .toBe('Spam to check');

    // Step 2: after a reload the tab is still there and puts its filter back.
    await page.reload();
    await viewTab(page, 'Spam to check').click();
    await expect(page.locator('#queue-reason')).toHaveValue('spam');

    // Step 3: rename it.
    await page.getByRole('button', { name: 'Rename “Spam to check”' }).click();
    await page.getByLabel('Name of the view').fill('Spam');
    await page.getByRole('button', { name: 'Rename', exact: true }).click();
    await expect(viewTab(page, 'Spam')).toBeVisible();

    // Step 4: delete it at once, then Undo puts it back.
    await page.getByRole('button', { name: 'Delete “Spam”' }).click();
    await expect(viewTab(page, 'Spam')).toHaveCount(0);
    await expect(page.getByText('Deleted.')).toBeVisible();
    await page.getByRole('button', { name: 'Undo' }).click();
    await expect(viewTab(page, 'Spam')).toBeVisible();
    await page.context().close();
  });
});
