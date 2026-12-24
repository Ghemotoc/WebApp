/**
 * A banned person asks for deletion, in a real browser (S1-E13-11; Laura, LEGAL, and Vera, PRIVACY,
 * 23 Dec 2026; GDPR art. 17).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * Local pg_cron never calls out, so the test wakes the email worker and the nightly job itself.
 * What it proves:
 * - support plan the deletion on the request's page with a note; the person's letter names the day and
 *   holds the link to the copy;
 * - support can let it happen the next night only after the copy was opened; then the job deletes the
 *   story and the profile, and the page says so;
 * - the ban still works: nobody can sign up again with the same address;
 * - while the twelve-month deletion only counts, support see the number (S1-E13-12), and a moderator can
 *   keep the ban of a person who was under 18, with a reason;
 * - support record an appeal that came by email, an admin keeps the ban, and the person gets the answer by
 *   email (S1-E10-30);
 * - the request's page passes axe and doesn't scroll sideways at every width.
 * Test data: one throwaway account per run with one story. The switch is off again afterwards.
 */
import { type APIRequestContext, type Browser } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { waitForEmail } from './support/mailpit';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount } from './support/testAccounts';
import { expect, test } from './support/test';

const workerKey = 'local-only-email-worker-key-not-for-staging';
const supportId = '00000000-0000-4000-8000-000000000011';
const run = String(Date.now() % 100_000_000).padStart(8, '0');
const email = `banned-deletion-${run}@example.com`;
const handle = `del_${run}`;
const storySlug = `banned-deletion-${run}`;
const requestId = `00000000-0000-4000-9e24-0000${run}`;

/** The throwaway account's user ID, read before the deletion replaces its address. */
let userId = '';

/** Turns the switch on or off. */
function setSwitch(isOn: boolean) {
  runSql(
    `update public.feature_flags set is_enabled = ${isOn} where key = 'banned_account_rights';`,
  );
}

/** Wakes the email worker, as pg_cron does every five minutes on the live site. */
async function sendEmails(request: APIRequestContext) {
  const answer = await request.post('/api/notification-emails', {
    headers: { Authorization: `Bearer ${workerKey}` },
  });
  expect(answer.ok()).toBe(true);
}

/** Bans the account as a moderator, and logs the request that came by email. */
async function banAndAsk() {
  const { client } = await signInPersona('moderator');
  const { error } = await client.rpc('admin_apply_sanction', {
    target_user_id: userId,
    wanted_kind: 'ban',
    note_text: 'e2e banned deletion',
    message_to_person: 'The account broke the rules many times.',
  });
  expect(error).toBeNull();
  runSql(`insert into public.data_requests (id, user_id, request_type, channel, received_on, due_on,
      identity, note, created_by_user_id, handled_by_user_id)
    values ('${requestId}', '${userId}', 'delete', 'email', current_date,
      (current_date + interval '1 month')::date, 'not_asked', 'e2e banned deletion', '${supportId}',
      '${supportId}');`);
}

/** Opens the request's page as support, in English. */
async function openRequest(browser: Browser) {
  runSql(`update public.profiles set locale = 'en' where handle = 'support';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('support')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(`/staff/data-requests/${requestId}`);
  return page;
}

test.describe('The deletion a banned person asks for (S1-E13-11)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(async () => {
    setSwitch(true);
    createTestAccount(email, 'Banned-Deletion-2026!', handle);
    userId = runSql(`select id from auth.users where email = '${email}'`).trim();
    runSql(`insert into public.stories (user_id, slug, title, language_code, category_id,
        completion_status, rating)
      values ('${userId}', '${storySlug}', 'The Harbor', 'en',
        (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages');`);
    await banAndAsk();
  });
  test.afterAll(() => {
    setSwitch(false);
    // The account stays banned: the staff log names it, and its rows can never be deleted.
    runSql(`delete from public.stories where slug = '${storySlug}';
      delete from public.settings where key = 'banned_account_rights_since';
      update public.profiles set locale = 'ro' where handle = 'support';`);
  });

  test('support see how many bans are past twelve months, and that nothing is deleted yet', async ({
    page,
  }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'support';`);
    await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
    await checkScreen(page, {
      address: '/staff/data-requests',
      width: 1440,
      theme: 'light',
      language: 'en',
    });
    const count = page.getByRole('region', { name: 'Banned accounts past 12 months' });
    await expect(count).toContainText('nothing is deleted');
  });

  test('a moderator keeps the ban of a person who was under 18, with a reason', async ({
    page,
  }) => {
    runSql(`update public.sanctions set was_under_18 = true where user_id = '${userId}';
      update public.profiles set locale = 'en' where handle = 'moderator';`);
    await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
    await page.goto(`/staff/users/${userId}`);
    await expect(page.getByText('may ask to end the ban early')).toBeVisible();
    await page.getByRole('button', { name: 'Keep the ban' }).click();
    await page.getByLabel('Why does the ban stay?').fill('The threats went on for months.');
    await page.getByRole('button', { name: 'Keep the ban' }).click();
    await expect(page.getByText('The ban stays. The reason is in the staff log.')).toBeVisible();
    runSql(`update public.profiles set locale = 'ro' where handle = 'moderator';`);
  });

  test('support record an appeal that came by email; an admin decides it and the answer goes by email', async ({
    browser,
    request,
  }) => {
    // Step 1: support paste the message on the account.
    runSql(`update public.profiles set locale = 'en' where handle in ('support', 'admin');`);
    const supportContext = await browser.newContext();
    await useSessionInBrowser(supportContext, (await signInPersona('support')).session);
    const support = await supportContext.newPage();
    const accountAddress = `/staff/users/${userId}`;
    await checkScreen(support, {
      address: accountAddress,
      width: 1440,
      theme: 'light',
      language: 'en',
    });
    await support.getByRole('button', { name: 'Record an appeal' }).click();
    const today = runSql(`select (now() at time zone 'Europe/Bucharest')::date;`).trim();
    await support.getByLabel('Day the email arrived').fill(today);
    await support.getByLabel('Message from the person').fill('It was one link.');
    await support.getByRole('button', { name: 'Record the appeal' }).click();
    await expect(support.getByText(/Appeal A-\d{6} is in the queue/)).toBeVisible();
    await supportContext.close();
    // Step 2: the admin, who didn't ban the person, keeps the decision.
    const adminContext = await browser.newContext();
    await useSessionInBrowser(adminContext, (await signInPersona('admin')).session);
    const admin = await adminContext.newPage();
    await checkScreen(admin, {
      address: '/staff/appeals',
      width: 1440,
      theme: 'night',
      language: 'en',
    });
    const card = admin.getByRole('listitem').filter({ hasText: `@${handle}` });
    await expect(card).toContainText('Received by email');
    await card.getByText('Keep the decision').click();
    await card.getByLabel('Note for the team').fill('Forty comments, one link.');
    await card.getByLabel('What we tell the person').fill('The link was in 40 comments.');
    await expect(card).toContainText('goes to them by email');
    await card.getByRole('button', { name: 'Send the decision' }).click();
    await expect(card).toHaveCount(0);
    await adminContext.close();
    // Step 3: the person's email.
    await sendEmails(request);
    const answer = await waitForEmail(email, 15_000, 'A-0');
    expect(answer.Text).toContain('The link was in 40 comments.');
    runSql(`update public.profiles set locale = 'ro' where handle in ('support', 'admin');`);
  });

  for (const view of everyView([`/staff/data-requests/${requestId}`])) {
    test(`axe: a banned person's request at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'support';`);
      await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
      await checkScreen(page, view);
    });
  }

  test('support plan it, the letter names the day, and the content goes once the copy is safe', async ({
    browser,
    request,
  }) => {
    test.setTimeout(90_000);
    // Step 1: support plan it. There is no "Ask them to confirm", because the person can't log in.
    await sendEmails(request);
    const staff = await openRequest(browser);
    const panel = staff.getByRole('region', { name: 'Deletion of a banned account' });
    await expect(panel).toBeVisible();
    await expect(staff.getByRole('button', { name: 'Ask them to confirm' })).toHaveCount(0);
    await panel.getByRole('button', { name: 'Plan the deletion' }).click();
    await panel.getByLabel('What was checked').fill('Wrote from the address of the account.');
    await panel.getByRole('button', { name: 'Plan it and send the letter' }).click();
    await expect(panel.getByText('Deletion on')).toBeVisible();
    await expect(panel.getByRole('button', { name: 'Delete tonight' })).toHaveCount(0);
    // Step 2: the letter names the day and holds the copy.
    await sendEmails(request);
    const letter = await waitForEmail(email, 15_000, 'deleted');
    expect(letter.Subject).toMatch(/^The data in the account will be deleted on \d+ \w+ \d{4}$/);
    expect(letter.Text).toMatch(/\/account-copy#[A-Za-z0-9_-]+/);
    expect(letter.Text).toContain('data protection authority');
    // Step 3: the copy was opened and its hour is over, and the person writes that it is safe.
    runSql(`update public.banned_account_copy_links set opened_at = now() - interval '2 hours'
      where user_id = '${userId}';`);
    await staff.reload();
    await panel.getByRole('button', { name: 'Delete tonight' }).click();
    await panel.getByLabel('How the person said that the copy is safe').fill('Replied by email.');
    await panel.getByRole('button', { name: 'Delete tonight' }).click();
    await expect(panel.getByRole('button', { name: 'Delete tonight' })).toBeVisible();
    // Step 4: the nightly job.
    runSql(`update public.account_deletions set requested_at = now() - interval '1 hour',
        delete_after = now() - interval '1 minute' where user_id = '${userId}';
      select public.delete_banned_accounts();`);
    await staff.reload();
    await expect(panel.getByText(/^Deleted\. Only the ban/)).toBeVisible();
    expect(runSql(`select count(*) from public.stories where slug = '${storySlug}'`).trim()).toBe(
      '0',
    );
    // Step 5: the ban still refuses the address.
    expect(runSql(`select public.is_email_banned('${email}')`).trim()).toBe('t');
  });
});
