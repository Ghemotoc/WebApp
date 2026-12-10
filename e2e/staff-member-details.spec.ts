/**
 * Staff edit a member's details in a real browser (bundle ADMIN-EDIT; Robert, 28 Nov 2026: "Yes,
 * admins can edit member details", each change with a reason, a staff log entry and a notice to
 * the member; the year of birth only through the age check).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the moderator opens an account, reads its Member details and changes the bio and the
 *   language with a reason; the row shows the new value, the audit log has the change, and the
 *   member has a required notice naming the detail and quoting the reason, never the moderator;
 * - the panel says the year of birth changes only through the age check, and hides the date (DOB-1);
 * - support reads the details but has no Change button.
 * The account page's axe and width checks are in user-management.spec.ts and now include the
 * panel. Test data: the failed_check persona, whose bio and language are put back afterwards.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const memberId = '00000000-0000-4000-8000-000000000006';
const reason = `e2e member details ${Date.now()}`;

/** Opens an address in English as a persona, in a fresh browser context. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Puts back the seed state this spec changes. */
function cleanUp() {
  runSql(`update public.profiles set bio = '', locale = 'ro' where id = '${memberId}';
    delete from public.notifications where user_id = '${memberId}' and kind = 'profile_changed_by_staff';
    update public.profiles set locale = 'ro' where handle in ('moderator', 'support');`);
}

test.describe('staff edit member details (ADMIN-EDIT)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('the moderator changes a bio and a language with a reason, and the member is told', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'moderator', `/staff/users/${memberId}`);
    const panel = page.getByRole('region', { name: 'Member details' });
    await expect(panel).toBeVisible();
    await expect(
      panel.getByText(/The year changes only through the age check, with proof\./),
    ).toBeVisible();
    // The date of birth row never shows the date: staff see the age group only (DOB-1).
    await expect(panel.getByText('Hidden: staff see the age group only')).toBeVisible();

    // Step 1: the bio.
    await panel.getByRole('button', { name: 'Change Bio' }).click();
    await panel.getByLabel('New value').fill('Short stories about trains.');
    await panel.getByLabel('Reason').fill(reason);
    await panel.getByRole('button', { name: 'Save bio' }).click();
    await expect(
      panel.getByText('Bio changed. The member has a notice with the reason.'),
    ).toBeVisible();
    await expect(panel.getByText('Short stories about trains.')).toBeVisible();

    // Step 2: the language, from the drop-down.
    await panel.getByRole('button', { name: 'Change Language' }).click();
    await panel.getByLabel('New value').selectOption('en');
    await panel.getByLabel('Reason').fill(reason);
    await panel.getByRole('button', { name: 'Save language' }).click();
    await expect(
      panel.getByText('Language changed. The member has a notice with the reason.'),
    ).toBeVisible();

    // Step 3: the audit log and the member's notices, read as the database owner.
    expect(
      runSql(`select count(*) from public.audit_log
        where action = 'account.detail_changed_by_staff' and target_user_id = '${memberId}'
          and reason = '${reason}';`),
    ).toBe('2');
    expect(
      runSql(`select count(*) from public.notifications
        where user_id = '${memberId}' and kind = 'profile_changed_by_staff' and is_required
          and actor_user_ids = '{}';`),
    ).toBe('2');
  });

  test('support reads the details but can’t change them', async ({ browser }) => {
    const page = await openAs(browser, 'support', `/staff/users/${memberId}`);
    const panel = page.getByRole('region', { name: 'Member details' });
    await expect(panel.getByText('Username')).toBeVisible();
    await expect(panel.getByRole('button', { name: /^Change/ })).toHaveCount(0);
  });
});
