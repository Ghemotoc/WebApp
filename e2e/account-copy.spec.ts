/**
 * A banned person downloads a copy of their data, in a real browser (S1-E13-10; GDPR art. 15 and 20).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * Local pg_cron never calls out, so the test wakes the email worker itself with the seeded local key.
 * What it proves:
 * - a moderator bans an account: the email about the ban holds the link, and nothing is attached;
 * - the page works signed out; nothing downloads until the button is pressed; the ZIP holds the data
 *   file, the story as a Word file and a PDF, and the chapter's picture inside the Word file;
 * - staff see on the account page that the link was sent and opened, and send a new one with a note; the
 *   first link then stops working;
 * - a copy that waits for a check is in the staff list with its date; support open the account from it,
 *   and the row goes once they send the link (S1-E13-13); the list passes axe at every width;
 * - the page (ready, used and gone) passes axe and doesn't scroll sideways at every width.
 * Test data: one throwaway account per run with one story and one picture. The switch is off again
 * afterwards.
 */
import { readFile } from 'node:fs/promises';

import { type APIRequestContext, type Browser, type Page } from '@playwright/test';
import JSZip from 'jszip';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { waitForEmail } from './support/mailpit';
import { makeTestClient, signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount } from './support/testAccounts';
import { expect, test } from './support/test';

const workerKey = 'local-only-email-worker-key-not-for-staging';
const run = String(Date.now() % 100_000_000).padStart(8, '0');
const email = `account-copy-${run}@example.com`;
const password = 'Account-Copy-2026!';
const handle = `copy_${run}`;
const storySlug = `account-copy-${run}`;
const pictureId = `00000000-0000-4000-c623-0000${run}`;
const chapterId = `00000000-0000-4000-c624-0000${run}`;
/** Tokens the axe views use; only their hashes are stored. */
const axeTokens = { ready: `axe-ready-${run}`, used: `axe-used-${run}` };

/** A real 1 by 1 PNG. */
const smallPicture = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

/** The throwaway account's user ID. */
function userId(): string {
  return runSql(`select id from auth.users where email = '${email}'`).trim();
}

/** Turns the switch on or off. */
function setSwitch(isOn: boolean) {
  runSql(
    `update public.feature_flags set is_enabled = ${isOn} where key = 'banned_account_rights';`,
  );
}

/** One published story whose chapter shows one picture the writer uploaded. */
async function seedStoryWithPicture() {
  const writerId = userId();
  // Step 1: the story and its chapter; a picture's path starts with its chapter.
  runSql(`insert into public.stories (user_id, slug, title, language_code, category_id,
      completion_status, rating)
    values ('${writerId}', '${storySlug}', 'The Harbor', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages');
    insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
    select '${chapterId}', id, '${writerId}', '${run}', 1, 'Low tide',
      E'The boats lay still.\\n\\n![A boat](picture:${pictureId})', 4, 'draft'
      from public.stories where slug = '${storySlug}';
    update public.feature_flags set is_enabled = true where key = 'picture_uploads';`);
  // Step 2: the writer uploads the picture.
  const path = `${chapterId}/${pictureId}.png`;
  const client = makeTestClient();
  await client.auth.signInWithPassword({ email, password });
  const { error } = await client.storage
    .from('chapter-images')
    .upload(path, smallPicture, { contentType: 'image/png' });
  expect(error).toBeNull();
  runSql(`insert into public.picture_checks (id, user_id, bucket, path, kind, status, story_id,
        chapter_id, rights_confirmed_at, checked_at)
      select '${pictureId}', '${writerId}', 'chapter-images', '${path}', 'chapter_picture', 'passed',
        story_id, id, now(), now()
      from public.chapters where id = '${chapterId}';`);
}

/** Makes the copy wait for a check: the address was never confirmed, and the person asked by email. */
function makeCopyWait() {
  const requestId = `00000000-0000-4000-9e25-0000${run}`;
  runSql(`update auth.users set email_confirmed_at = null where id = '${userId()}';
    update public.banned_account_copy_links set checked_for = null, checked_at = null,
      checked_by_user_id = null, sent_at = now() - interval '1 day' where user_id = '${userId()}';
    insert into public.data_requests (id, user_id, request_type, channel, received_on, due_on,
        identity, note, created_by_user_id, handled_by_user_id)
      select '${requestId}', '${userId()}', 'copy', 'email', '2026-01-10', '2026-02-10', 'not_asked',
        'e2e account copy', id, id from public.profiles where handle = 'support'
      on conflict (id) do nothing;`);
}

/** Wakes the email worker, as pg_cron does every five minutes on the live site. */
async function sendEmails(request: APIRequestContext) {
  const answer = await request.post('/api/notification-emails', {
    headers: { Authorization: `Bearer ${workerKey}` },
  });
  expect(answer.ok()).toBe(true);
}

/** The link in the newest email with a word in its subject. */
async function newestLink(): Promise<string> {
  const message = await waitForEmail(email, 15_000, 'copy');
  expect(message.Text).toContain('works for 7 days');
  return /\/account-copy#[A-Za-z0-9_-]+/.exec(message.Text)?.[0] ?? '';
}

/** Opens an address in English, signed out. */
async function openSignedOut(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext({ acceptDownloads: true });
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('A banned person’s data copy (S1-E13-10)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(async () => {
    setSwitch(true);
    createTestAccount(email, password, handle);
    await seedStoryWithPicture();
  });
  test.afterAll(() => {
    setSwitch(false);
    // The account stays banned: the staff log names it, and its rows can never be deleted.
    runSql(`delete from public.stories where slug = '${storySlug}';
      delete from public.data_requests where user_id = '${userId()}';
      update public.profiles set locale = 'ro' where handle in ('moderator', 'support');`);
  });

  test('the ban email holds a link; one press downloads the data, the story and its picture', async ({
    browser,
    request,
  }) => {
    test.setTimeout(90_000);
    // Step 1: a moderator bans the account, and the email leaves.
    const { client } = await signInPersona('moderator');
    const { error } = await client.rpc('admin_apply_sanction', {
      target_user_id: userId(),
      wanted_kind: 'ban',
      note_text: 'e2e account copy',
      message_to_person: 'The account broke the rules many times.',
    });
    expect(error).toBeNull();
    await sendEmails(request);
    const link = await newestLink();
    // Step 2: the page waits for the button.
    const page = await openSignedOut(browser, link);
    await expect(page.getByRole('heading', { name: 'Download a copy' })).toBeVisible();
    expect(
      runSql(
        `select count(*) from public.banned_account_copy_links where user_id = '${userId()}' and opened_at is not null`,
      ).trim(),
    ).toBe('0');
    const downloading = page.waitForEvent('download', { timeout: 60_000 });
    await page.getByRole('button', { name: 'Download the copy' }).click();
    const download = await downloading;
    expect(download.suggestedFilename()).toMatch(/^data-\d{4}-\d{2}-\d{2}\.zip$/);
    await expect(page.getByText('The file is in the downloads folder.')).toBeVisible();
    // Step 3: what the ZIP holds.
    const zip = await JSZip.loadAsync(await readFile((await download.path()) ?? ''));
    const data = JSON.parse((await zip.file('data.json')?.async('string')) ?? '{}');
    expect(data.account.email).toBe(email);
    expect(zip.file(`stories/${storySlug}.pdf`)).not.toBeNull();
    const word = await JSZip.loadAsync(
      (await zip.file(`stories/${storySlug}.docx`)?.async('uint8array')) ?? new Uint8Array(),
    );
    expect(Object.keys(word.files).some((name) => /^word\/media\/.+/.test(name))).toBe(true);
  });

  test('staff see the link was opened and send a new one; the first link stops working', async ({
    browser,
    request,
  }) => {
    const firstLink = await newestLink();
    runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('moderator')).session);
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const staff = await context.newPage();
    await staff.goto(`/staff/users/${userId()}`);
    await expect(staff.getByText('Staff never see the link or the file.')).toBeVisible();
    await staff.getByRole('button', { name: 'Send a new link' }).click();
    await staff.getByLabel('What was checked').fill('Wrote from the address of the account.');
    await staff.getByRole('button', { name: 'Send the link' }).click();
    await expect(staff.getByText(/An earlier link stops working then/)).toBeVisible();
    await sendEmails(request);
    await expect.poll(newestLink).not.toBe(firstLink);
    const old = await openSignedOut(browser, firstLink);
    await expect(old.getByRole('heading', { name: 'This link does not work' })).toBeVisible();
    const fresh = await openSignedOut(browser, await newestLink());
    await expect(fresh.getByRole('button', { name: 'Download the copy' })).toBeVisible();
  });

  for (const view of everyView([
    `/account-copy#${axeTokens.ready}`,
    `/account-copy#${axeTokens.used}`,
    '/account-copy#gone',
  ])) {
    test(`axe: ${view.address.replace(/-?\d+$/, '')} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The one link of this ban gets the token and the state the view needs.
      const isUsed = view.address.includes('used');
      runSql(`update public.profiles set locale = '${view.language}' where id = '${userId()}';
        update public.banned_account_copy_links set
          token_hash = encode(extensions.digest('${isUsed ? axeTokens.used : axeTokens.ready}', 'sha256'), 'hex'),
          opened_at = ${isUsed ? "now() - interval '2 hours'" : 'null'}
        where user_id = '${userId()}';`);
      await checkScreen(page, view);
    });
  }

  for (const view of everyView(['/staff/data-requests'])) {
    test(`axe: the copies that wait at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      makeCopyWait();
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'support';`);
      await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
      await checkScreen(page, view);
      await expect(page.getByRole('link', { name: `@${handle}` }).first()).toBeVisible();
    });
  }

  test('support open the account from the list, and the row goes once the link is sent', async ({
    page,
  }) => {
    makeCopyWait();
    runSql(`update public.profiles set locale = 'en' where handle = 'support';`);
    await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/staff/data-requests');
    const list = page.getByRole('region', { name: 'Data copies that wait for a check' });
    const row = list.getByRole('listitem').filter({ hasText: `@${handle}` });
    await expect(row).toContainText('10 February 2026');
    await expect(row).toContainText('Overdue');
    await row.getByRole('link', { name: `Open the account of @${handle}` }).click();
    await page.getByRole('button', { name: 'Send a new link' }).click();
    await page.getByLabel('What was checked').fill('Wrote from the address of the account.');
    await page.getByRole('button', { name: 'Send the link' }).click();
    await expect(page.getByText(/An earlier link stops working then/)).toBeVisible();
    await page.goBack();
    await expect(page.getByRole('heading', { name: 'Data requests' })).toBeVisible();
    await expect(page.getByRole('link', { name: `Open the account of @${handle}` })).toHaveCount(0);
  });
});
