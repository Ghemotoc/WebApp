/**
 * Two people, one computer, in a real browser: after the first logs out, the second sees nothing of
 * the first.
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a page the first person had open is empty for the second, also before the database has answered;
 * - the recent searches are gone;
 * - a draft of a thread is not shown to the second person, and is still there for its writer.
 * Test data: two throwaway accounts and one support request, removed afterwards.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { createTestAccount, removeTestAccount } from './support/testAccounts';

const password = 'first secret passphrase';

/** Logs in through the form, without loading the site again. */
async function logIn(page: Page, { email, handle }: { email: string; handle: string }) {
  await openInside(page, '/sign-in');
  await page.getByLabel('Email', { exact: true }).fill(email);
  await page.getByLabel('Password', { exact: true }).fill(password);
  await page.getByRole('button', { name: 'Log in', exact: true }).click();
  await expect(page.getByRole('heading', { level: 1, name: new RegExp(handle) })).toBeVisible();
}

/** Logs out through the account menu. */
async function logOut(page: Page) {
  await page.getByRole('button', { name: /^Account and settings/ }).click();
  await page.getByRole('button', { name: 'Log out', exact: true }).click();
  await expect(page.getByRole('link', { name: 'Log in' }).first()).toBeVisible();
}

/** Opens an address as a link inside the site does, so what the page remembers stays. */
async function openInside(page: Page, address: string) {
  await page.evaluate((path) => {
    window.history.pushState({}, '', path);
    window.dispatchEvent(new PopStateEvent('popstate'));
  }, address);
}

test('the next person on a shared computer sees nothing of the last one', async ({ browser }) => {
  const stamp = Date.now();
  const first = { email: `first-${stamp}@example.com`, handle: `first.${stamp}` };
  const second = { email: `second-${stamp}@example.com`, handle: `second.${stamp}` };
  const subject = `Only for the first person ${stamp}`;
  for (const person of [first, second]) createTestAccount(person.email, password, person.handle);
  runSql(`insert into public.support_tickets (requester_user_id, subject, channel, language, last_message_at)
    select id, '${subject}', 'in_app', 'en', now() from public.profiles where handle = '${first.handle}';`);
  try {
    const context = await browser.newContext();
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const page = await context.newPage();
    await page.goto('/');

    // Step 1: the first person reads the requests, searches, starts a thread and logs out.
    await logIn(page, first);
    await openInside(page, '/support');
    await expect(page.getByText(subject)).toBeVisible();
    await page.evaluate(() => localStorage.setItem('recent-searches', '["a private word"]'));
    await openInside(page, '/forums/first-chapters/new');
    await page.getByLabel('Title').fill('A thread for later');
    await logOut(page);

    // Step 2: the second person logs in on the same page. The database answers late.
    await logIn(page, second);
    await page.route('**/rest/v1/**support**', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 2000));
      await route.continue();
    });
    await openInside(page, '/support');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    // Counted at once: a check that waits would pass when the late answer arrives.
    expect(await page.getByText(subject).count()).toBe(0);
    expect(await page.evaluate(() => localStorage.getItem('recent-searches'))).not.toContain(
      'private',
    );
    await openInside(page, '/forums/first-chapters/new');
    await expect(page.getByLabel('Title')).toHaveValue('');

    // Step 3: the first person comes back and finds the draft.
    await logOut(page);
    await logIn(page, first);
    await openInside(page, '/forums/first-chapters/new');
    await expect(page.getByLabel('Title')).toHaveValue('A thread for later');
  } finally {
    runSql(`delete from public.support_tickets where subject = '${subject}';`);
    for (const person of [first, second]) removeTestAccount(person.email);
  }
});
