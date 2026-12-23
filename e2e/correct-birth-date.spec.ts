/**
 * Staff correct a wrong date of birth, the year included (S1-E2-28; Laura, LEGAL, 23 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, for a throwaway account that says 17 while its member is 20:
 * - an earlier date is refused on the account page until a document came, and staff ask for one;
 * - the member sees "Send one document" on any page, can still use the site and sends it;
 * - a moderator reads the date on the document: one that doesn't fit the decision is refused and the
 *   file stays; the right one corrects the account and deletes the file;
 * - the three screens pass axe and fit at 390, 768 and 1440 px.
 * The rules themselves are pgTAP 607. Test data: one @example.com account per run.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { makeTestClient, signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount } from './support/testAccounts';

const stamp = Date.now() % 100_000_000;
const email = `birth-date-${stamp}@example.com`;
const handle = `birth_date_${stamp}`;
const password = 'a long and private passphrase';
/** The account says 17; the document shows 20 or 21. */
const thisYear = new Date().getFullYear();
const documentDate = `${thisYear - 21}-05-14`;

/** A 1 x 1 PNG, the smallest picture the proof form takes. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

/** The account's ID. */
function accountId(): string {
  return runSql(`select id from public.profiles where handle = '${handle}';`).trim();
}

/** How many proof files of the account are still kept. */
function keptFiles(): string {
  return runSql(
    `select count(*) from public.age_proof_files where user_id = '${accountId()}';`,
  ).trim();
}

/** Opens an address in English, signed in as the member. */
async function openAsMember(browser: Browser, address: string): Promise<Page> {
  const { data, error } = await makeTestClient().auth.signInWithPassword({ email, password });
  if (error !== null || data.session === null)
    throw new Error('Could not sign the test account in');
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, data.session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Opens an address in English as the moderator. */
async function openAsModerator(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('moderator')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('staff correct a wrong date of birth (S1-E2-28)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    createTestAccount(email, password, handle);
    // Only a staff correction may move the year, so the set-up names the account the same way.
    runSql(`select set_config('app.birth_date_correction', '${accountId()}', false);
      update public.profiles set birth_date = (current_date - interval '17 years 1 month')::date
      where handle = '${handle}';`);
  });
  test.afterAll(() => {
    // The audit log names the account, so its profile stays; what can go, goes.
    runSql(`delete from public.manual_age_checks where user_id = '${accountId()}' and status = 'open';
      update public.profiles set locale = 'ro' where handle = 'moderator';`);
  });

  test('an earlier date waits for a document, and staff ask for it', async ({ browser }) => {
    const page = await openAsModerator(browser, `/staff/users/${accountId()}`);
    const panel = page.getByRole('region', { name: 'Member details' });
    await panel.getByRole('button', { name: 'Change Date of birth' }).click();
    await panel.getByLabel('Corrected date of birth').fill(documentDate);
    await expect(panel.getByText(/^Age on this date of birth: 2\d$/)).toBeVisible();
    await panel.getByLabel('Reason').fill('The member wrote to support.');
    await panel.getByRole('button', { name: 'Save date of birth' }).click();
    await expect(
      panel.getByText(/makes the member older, so a document comes first/),
    ).toBeVisible();
    await panel.getByRole('button', { name: 'Ask for a document' }).click();
    await panel.getByLabel('Reason').last().fill('The member says 20.');
    await panel.getByRole('button', { name: 'Send the request' }).click();
    await expect(panel.getByText(/^Asked\. The member has a message/)).toBeVisible();
  });

  test('the member keeps using the site and sends a document', async ({ browser }) => {
    const page = await openAsMember(browser, '/legal');
    await expect(page.getByRole('heading', { name: 'Send one document' })).toBeVisible();
    await page.getByRole('link', { name: 'Send document' }).click();
    await expect(page).toHaveURL(/\/age-check\/proof$/);
    await page.getByRole('combobox', { name: 'Document' }).selectOption('passport');
    await page
      .getByLabel('The file', { exact: true })
      .setInputFiles({ name: 'passport.png', mimeType: 'image/png', buffer: tinyPng });
    await page.getByRole('button', { name: 'Send proof' }).click();
    await expect(page.getByText('Proof received').first()).toBeVisible();
    await page.goto('/legal');
    await expect(page.getByRole('heading', { name: 'Send one document' })).toHaveCount(0);
  });

  test('a moderator corrects the date from the document', async ({ browser }) => {
    const page = await openAsModerator(browser, '/staff/users/age-checks');
    const card = page
      .getByRole('listitem')
      .filter({ has: page.getByRole('heading', { name: `@${handle}` }) });
    await expect(card.getByText(/Asked for by staff to correct a wrong date/)).toBeVisible();
    await card.getByRole('button', { name: 'Decide' }).click();
    await card.getByLabel('Date of birth on the document').fill(documentDate);
    await card.getByRole('textbox', { name: /^Reason/ }).fill('Read on the passport.');
    // A decision that doesn't fit the date is refused, and the document is still there to read again.
    await card.getByRole('combobox', { name: 'Decision' }).selectOption('passed_13');
    await card.getByRole('button', { name: 'Save the decision' }).click();
    await expect(page.getByText(/The date and the decision don’t agree/)).toBeVisible();
    expect(keptFiles()).toBe('1');
    await card.getByRole('combobox', { name: 'Decision' }).selectOption('passed_18');
    await card.getByRole('button', { name: 'Save the decision' }).click();
    await expect(page.getByRole('heading', { name: `@${handle}` })).toHaveCount(0);
    expect(keptFiles()).toBe('0');
    expect(
      runSql(`select concat_ws('|', birth_date, birth_year) from public.profiles
        where handle = '${handle}';`).trim(),
    ).toBe(`${documentDate}|${thisYear - 21}`);
  });

  for (const view of everyView(['/age-check', '/age-check/proof', '/legal'])) {
    test(`axe: ${view.address} while a document is wanted at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = '${handle}';
        insert into public.manual_age_checks (user_id, is_for_birth_date)
        values ('${accountId()}', true) on conflict do nothing;`);
      const page = await openAsMember(browser, '/legal');
      await page.setViewportSize({ width: view.width, height: 1000 });
      await checkScreen(page, view);
    });
  }
});
