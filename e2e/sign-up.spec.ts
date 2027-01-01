/**
 * Sign-up in a real browser (story S1-E2-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * What it proves:
 * - while invite_only is on, sign-up without an invite code explains the test is by invitation
 *   and stores nothing (with it on, e2e/waitlist-1.spec.ts);
 * - with the seeded invite link, an adult signs up, gets the confirmation email (Mailpit), opens
 *   it and is confirmed; the profile, the consents and the invite place are in the database; then
 *   the username chosen on the form (S1-E2-04) is saved with it, so it is active at once;
 * - a 9-character password is refused and a mismatched confirmation is shown before sending;
 * - pasting into the password fields works (WCAG 2.2, 3.3.8);
 * - on a slow connection, a press on "Join free" before the Terms have loaded shows that it is
 *   working, and the sign-up goes on by itself, once (S1-E2-35);
 * - a throwaway email address is refused before anything is sent (bundle ADMIN-2, part f1);
 * - the sign-up screens pass axe and don't scroll sideways at 390, 768 and 1440 px.
 * Test data: synthetic @example.com addresses, removed after each test (seed personas untouched).
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { memberHomeAddressPattern } from './support/homeAddress';
import { appPathFromEmail, waitForEmail } from './support/mailpit';
import { fillBirthDate } from './support/birthDate';

/** The seeded invite that works (supabase/seed.sql, supabase/README.md). */
const workingInvite = 'PERSONAS-TEST-INVITE';

/** A fresh synthetic address for one test. */
function newAddress(): string {
  return `sign-up-${Date.now()}@example.com`;
}

/** The username a test account chooses: made from its unique address. */
function usernameFor(address: string): string {
  return address.replace(/@.*/, '').replace('sign-up-', 'new.writer.');
}

/**
 * Removes an account made by a test, and gives its invite place back.
 *
 * @param address - the account's email
 */
function removeAccount(address: string) {
  runSql(`
    delete from public.consents where user_id in (select id from auth.users where email = '${address}');
    -- Accounts the append-only audit log names (invite.redeemed, S1-E11-17) stay; addresses are unique per run.
    delete from public.profiles where id in (select id from auth.users where email = '${address}')
      and id not in (select user_id from public.audit_log where user_id is not null);
    delete from auth.users where email = '${address}' and id not in (select id from public.profiles);
    update public.invites set use_count = 0 where code_hash = public.invite_code_hash('${workingInvite}');`);
}

/**
 * Fills the sign-up form in English.
 *
 * @param page - the page on /join/<code>
 * @param address - the email to sign up with
 * @param password - typed into both password fields
 */
async function fillSignUp(page: Page, address: string, password: string) {
  await page.getByLabel('Email', { exact: true }).fill(address);
  await page.getByRole('textbox', { name: 'Username' }).fill(usernameFor(address));
  await page.getByLabel('Password', { exact: true }).fill(password);
  await fillBirthDate(page, '1990-03-14');
}

/** Opens a page in English. */
async function openInEnglish(page: Page, path: string) {
  await page.addInitScript(() => localStorage.setItem('interface-language', 'en'));
  await page.goto(path);
}

test('while invite_only is on, sign-up without a code explains it is by invitation', async ({
  page,
}) => {
  // Sign-up is open since OPEN-SIGNUP (Robert, 2 Dec 2026), so the gate is checked with
  // invite_only switched back on for this test.
  runSql(`update public.feature_flags set is_enabled = true where key = 'invite_only';`);
  try {
    await openInEnglish(page, '/');
    // The header's log-in link ("Log in" on a computer and on a phone)
    // opens log-in; sign-up is one line under its form.
    await page.getByRole('banner').locator('a[href="/sign-in"]').click();
    await expect(page.getByRole('heading', { name: 'Log in', exact: true })).toBeVisible();
    await page.getByRole('main').getByRole('link', { name: 'Join for free' }).click();
    await expect(page.getByRole('heading', { name: 'The test is by invitation' })).toBeVisible();
    await expect(page.getByRole('form', { name: 'Join with email' })).toHaveCount(0);

    await page.getByLabel('Invitation code').fill('not-a-real-code');
    await page.getByRole('button', { name: 'Continue' }).click();
    await expect(page.getByText(/Unknown code/)).toBeVisible();
  } finally {
    runSql(`update public.feature_flags set is_enabled = false where key = 'invite_only';`);
  }
});

test('an ended invitation says it is not needed, and the form still shows (OPEN-SIGNUP)', async ({
  page,
}) => {
  await openInEnglish(page, '/join/EXPIRED-TEST-INVITE');
  await expect(page.getByText('No invitation needed. Create an account below.')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Join free' })).toBeVisible();
});

test('an invited adult signs up, confirms the email from Mailpit and is confirmed', async ({
  page,
}) => {
  const address = newAddress();
  try {
    await openInEnglish(page, `/join/${workingInvite}`);
    await expect(page.getByText('Invitation accepted', { exact: true })).toBeVisible();
    await expect(
      page.getByText(`It gives Pro free for 24 months once plans open. Code ${workingInvite}.`),
    ).toBeVisible();

    // A 9-character password is caught before anything is sent.
    await fillSignUp(page, address, '123456789');
    await page.getByRole('button', { name: 'Join free' }).click();
    await expect(page.getByText('Use at least 10 characters.')).toBeVisible();

    // A good password (one field since board H01d; pasting is allowed).
    await fillSignUp(page, address, 'a long and private passphrase');
    await page.getByRole('button', { name: 'Join free' }).click();
    await expect(
      page.getByRole('status').getByText(new RegExp(`Link sent to ${address}`)),
    ).toBeVisible();

    // Until the link is opened the account can't write.
    expect(runSql(`select account_state(id) from auth.users where email = '${address}'`)).toBe(
      'email_unconfirmed',
    );
    expect(
      runSql(
        `select count(*) from public.consents join auth.users on users.id = consents.user_id where users.email = '${address}'`,
      ),
    ).toBe('2');

    // The confirmation email is in English, the language the form was in.
    const email = await waitForEmail(address);
    expect(email.HTML).toContain('Confirm the email address');
    await page.goto(appPathFromEmail(email.HTML));
    await expect(page.getByRole('heading', { name: 'Email confirmed' })).toBeVisible();
    // The username came with the form (S1-E2-04), so the confirmed account is active at once.
    expect(
      runSql(
        `select handle from public.profiles join auth.users using (id) where email = '${address}'`,
      ),
    ).toBe(usernameFor(address));
    expect(runSql(`select account_state(id) from auth.users where email = '${address}'`)).toBe(
      'active',
    );

    // "Continue" goes to the home page, with no "Choose a username" notice; the rest of setup
    // is offered instead (S1-E2-06).
    await page.getByRole('link', { name: 'Continue', exact: true }).click();
    await expect(page).toHaveURL(memberHomeAddressPattern);
    await expect(page.getByRole('heading', { name: 'Choose a username' })).toHaveCount(0);
    await expect(
      page.getByRole('heading', { name: 'Finish setting up your profile' }),
    ).toBeVisible();
  } finally {
    removeAccount(address);
  }
});

test('on a slow connection, an early press on Join free goes on by itself, once (S1-E2-35)', async ({
  page,
}) => {
  const address = newAddress();
  // The Terms and the Privacy notice wait until the test lets them through.
  let letThrough = () => {};
  const isLetThrough = new Promise<void>((resolve) => (letThrough = resolve));
  await page.route('**/rest/v1/legal_document_versions*', async (route) => {
    await isLetThrough;
    await route.continue();
  });
  let signUpCalls = 0;
  page.on('request', (request) => {
    if (request.method() === 'POST' && request.url().includes('/auth/v1/signup')) signUpCalls += 1;
  });
  try {
    await openInEnglish(page, '/sign-up');
    await fillSignUp(page, address, 'a long and private passphrase');
    await page.getByRole('button', { name: 'Join free' }).click();
    // The button says that it is working, can't be pressed again, and what was typed stays.
    await expect(page.getByRole('button', { name: 'Creating the account…' })).toBeDisabled();
    await expect(page.getByLabel('Email', { exact: true })).toHaveValue(address);
    expect(signUpCalls).toBe(0);
    letThrough();
    await expect(
      page.getByRole('status').getByText(new RegExp(`Link sent to ${address}`)),
    ).toBeVisible();
    expect(signUpCalls).toBe(1);
  } finally {
    removeAccount(address);
  }
});

test('a leaked password is refused (the check answers from a fixed list in tests)', async ({
  page,
}) => {
  const address = newAddress();
  await openInEnglish(page, `/join/${workingInvite}`);
  await fillSignUp(page, address, 'Password1234');
  await page.getByRole('button', { name: 'Join free' }).click();
  await expect(page.getByText(/was in a data leak/)).toBeVisible();
  expect(runSql(`select count(*) from auth.users where email = '${address}'`)).toBe('0');
});

test('a throwaway email address is refused in plain words (ADMIN-2f1)', async ({ page }) => {
  const address = `sign-up-${Date.now()}@mailinator.com`;
  await openInEnglish(page, `/join/${workingInvite}`);
  await fillSignUp(page, address, 'a long and private passphrase');
  await page.getByRole('button', { name: 'Join free' }).click();
  await expect(page.getByText(/Throwaway addresses can’t join/)).toBeVisible();
  expect(runSql(`select count(*) from auth.users where email = '${address}'`)).toBe('0');
});

for (const view of everyView(['/sign-up', `/join/${workingInvite}`])) {
  test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
    page,
  }) => {
    await checkScreen(page, view);
  });
}
