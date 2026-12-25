/**
 * Pinned pages and recent records in a real browser (story S1-E11-42, STAFF-1; staff redesign
 * approved by Robert, 27 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - "Pin to menu" on a menu page puts it in the Pinned list at the top of the side menu, with
 *   "Pinned. Undo", and Undo takes it out again (criterion 1);
 * - Unpin in the menu takes it out with "Unpinned. Undo" (criterion 2);
 * - opening one record page keeps its kind and ID, never its content, for Recent (criteria 3
 *   and 4; the list itself shows in S1-E11-43's search box);
 * - the pinned menu passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: seed personas; the moderator's staff_preferences row is removed before and after.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** adult_writer's account ID (supabase/README.md), opened as a record. */
const adultWriterId = '00000000-0000-4000-8000-000000000001';

/** Opens an address in English as a persona, on a wide screen. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Forgets the moderator's and the owner's pins and recent records. */
function forgetPreferences() {
  runSql(`delete from public.staff_preferences where user_id in
    (select id from public.profiles where handle in ('moderator', 'owner'));`);
}

/** The Pinned list in the side menu. */
function pinnedList(page: Page) {
  return page.getByRole('navigation', { name: 'Staff' }).getByRole('region', { name: 'Pinned' });
}

/**
 * How many pages the moderator has pinned in the database. The menu changes before the save is done,
 * so a test asks with `expect.poll()` until the number is there.
 */
function savedPinCount(): string {
  return runSql(`select cardinality(pinned_pages) from public.staff_preferences
    where user_id = (select id from public.profiles where handle = 'moderator');`);
}

test.describe('pinned pages and recent records (S1-E11-42)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(forgetPreferences);
  test.afterAll(() => {
    forgetPreferences();
    runSql(`update public.profiles set locale = 'ro' where handle in ('owner', 'moderator');`);
  });

  test('a page is pinned to the top of the menu, with Undo', async ({ browser }) => {
    const page = await openAs(browser, 'moderator', '/staff/moderation');
    // Step 1: pin the queue; it shows under Pinned, and the button says so.
    await page.getByRole('button', { name: 'Pin to menu' }).click();
    await expect(pinnedList(page).getByRole('link', { name: 'Moderation' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Pinned to menu' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    // Step 2: "Pinned. Undo" takes it out again.
    const note = page.locator('[aria-live]').filter({ hasText: 'Pinned.' });
    await note.getByRole('button', { name: 'Undo' }).click();
    await expect(pinnedList(page)).toHaveCount(0);
    await expect.poll(savedPinCount).toBe('0');
    // Step 3: pinned again, it survives a reload: it is kept in the database.
    await page.getByRole('button', { name: 'Pin to menu' }).click();
    await expect(pinnedList(page).getByRole('link', { name: 'Moderation' })).toBeVisible();
    await expect.poll(savedPinCount).toBe('1');
    await page.reload();
    await expect(pinnedList(page).getByRole('link', { name: 'Moderation' })).toBeVisible();
    await page.context().close();
  });

  test('Unpin in the menu takes a page out, with Undo', async ({ browser }) => {
    const page = await openAs(browser, 'moderator', '/staff/users');
    await pinnedList(page).getByRole('button', { name: 'Unpin Moderation' }).click();
    await expect(pinnedList(page)).toHaveCount(0);
    await expect(page.locator('[aria-live]').filter({ hasText: 'Unpinned.' })).toBeVisible();
    await expect.poll(savedPinCount).toBe('0');
    await page.context().close();
  });

  test('an opened record is kept by kind and ID only', async ({ browser }) => {
    const page = await openAs(browser, 'moderator', `/staff/users/${adultWriterId}`);
    await expect
      .poll(() =>
        runSql(`select recent_records -> 0 ->> 'kind', recent_records -> 0 ->> 'id',
          (select array_agg(key order by key) from jsonb_object_keys(recent_records -> 0) as key)
          from public.staff_preferences
          where user_id = (select id from public.profiles where handle = 'moderator');`),
      )
      .toBe(`account|${adultWriterId}|{at,id,kind}`);
    await page.context().close();
  });

  for (const view of everyView(['/staff/audit-log'])) {
    test(`axe, pinned menu: ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      runSql(`insert into public.staff_preferences (user_id, pinned_pages)
        select id, array['/staff/audit-log'] from public.profiles where handle = 'owner'
        on conflict (user_id) do update set pinned_pages = excluded.pinned_pages;`);
      const { session } = await signInPersona('owner');
      await useSessionInBrowser(page.context(), session);
      await checkScreen(page, view);
    });
  }
});
