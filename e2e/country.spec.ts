/**
 * The country from the connection, in a real browser (story S1-E2-10).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * What it proves:
 * - an invited adult's sign-up stores only the country code from the connection (signed by the
 *   local stand-in of our Pages Function), and Settings never shows it (AUD-2: never asked, never
 *   editable, never shown);
 * - an invitation works from a country outside the markets too (Q6);
 * - once sign-up is public, a country outside the markets or an unknown one still gets the sign-up
 *   form, because every country is open (Robert, 30 Nov 2026), and an under-16 in a 16-and-over
 *   country (Australia, Q19) is refused with nothing kept.
 * How the country is faked: the local server reads an X-Fake-Country header (never on Cloudflare).
 * Test data: synthetic @example.com addresses, removed afterwards; flags and markets are put back.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { memberHomeAddressPattern } from './support/homeAddress';
import { appPathFromEmail, waitForEmail } from './support/mailpit';
import { fillBirthDate, bornYearsAgo } from './support/birthDate';

/** The seeded invite that works (supabase/seed.sql). */
const workingInvite = 'PERSONAS-TEST-INVITE';

/** Puts the local test secret in Vault, as Robert does by hand on staging (S1-E2-10). */
function useTestSecret() {
  runSql(`
    select vault.create_secret('local-e2e-signup-secret', 'signup_context_secret')
      where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
    select vault.update_secret(id, 'local-e2e-signup-secret') from vault.secrets where name = 'signup_context_secret';`);
}

/** Opens sign-up in English, as if connecting from a country. */
async function openSignUpFrom(page: Page, country: string, path = `/join/${workingInvite}`) {
  await page.setExtraHTTPHeaders({ 'X-Fake-Country': country });
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(path);
}

/** Fills the sign-up form, with the date of birth as YYYY-MM-DD. */
async function fillSignUp(page: Page, address: string, birthDate: string) {
  await page.getByLabel('Email', { exact: true }).fill(address);
  // A username from the unique address (S1-E2-04): letters, digits and dots only.
  await page
    .getByRole('textbox', { name: 'Username' })
    .fill(address.replace(/@.*/, '').replace(/[^a-z0-9]+/g, '.'));
  await page.getByLabel('Password', { exact: true }).fill('a long and private passphrase');
  await page.getByLabel('Confirm password').fill('a long and private passphrase');
  await fillBirthDate(page, birthDate);
  await page.getByRole('checkbox', { name: /I agree to the/ }).check();
}

/** Removes a test account and gives its invite place back. */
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
 * Opens sign-up to minors too (adults_only off), or puts the switches back as the migrations
 * leave them: sign-up open to adults, invite_only off (OPEN-SIGNUP; Robert, 2 Dec 2026).
 */
function setPublicSignUp(isPublic: boolean) {
  runSql(
    `update public.feature_flags set is_enabled = ${String(!isPublic)} where key = 'adults_only';
     update public.feature_flags set is_enabled = false where key = 'invite_only';`,
  );
}

test.describe('country from the connection (S1-E2-10)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(useTestSecret);
  test.afterAll(() => {
    setPublicSignUp(false);
    runSql(`update public.markets set is_open = false where country_code = 'AU';`);
  });

  test('an invited adult from Romania signs up and only the country code is kept', async ({
    page,
  }) => {
    const address = `country-ro-${Date.now()}@example.com`;
    try {
      await openSignUpFrom(page, 'RO');
      await fillSignUp(page, address, '1990-03-14');
      await page.getByRole('button', { name: 'Create account' }).click();
      await expect(page.getByRole('status').getByText(/We sent a link/)).toBeVisible();
      expect(
        runSql(
          `select country_code from public.profiles join auth.users on users.id = profiles.id where users.email = '${address}'`,
        ),
      ).toBe('RO');

      // Confirm, then Settings never shows the country: it is never asked, never editable and
      // never shown (AUD-2; Robert, 12 Dec 2026, 05:21 UTC; replaces MARKETS-1's picker).
      await page.goto(appPathFromEmail((await waitForEmail(address)).HTML));
      await page.getByRole('link', { name: 'Continue', exact: true }).click();
      await expect(page).toHaveURL(memberHomeAddressPattern);
      await page.goto('/settings');
      await expect(page.getByRole('heading').first()).toBeVisible();
      await expect(page.getByText('Romania', { exact: true })).toHaveCount(0);
    } finally {
      removeAccount(address);
    }
  });

  test('while the test is invited adults only, an invitation works from a closed country', async ({
    page,
  }) => {
    const address = `country-gb-${Date.now()}@example.com`;
    try {
      await openSignUpFrom(page, 'GB');
      await fillSignUp(page, address, '1990-03-14');
      await page.getByRole('button', { name: 'Create account' }).click();
      await expect(page.getByRole('status').getByText(/We sent a link/)).toBeVisible();
      expect(
        runSql(
          `select country_code from public.profiles join auth.users on users.id = profiles.id where users.email = '${address}'`,
        ),
      ).toBe('GB');
    } finally {
      removeAccount(address);
    }
  });

  test('once sign-up is public with the waiting list off, a country outside the markets or an unknown one gets the sign-up form', async ({
    page,
  }) => {
    // Every country is open (Robert, 30 Nov 2026): nobody is sent to the "not open yet" page.
    setPublicSignUp(true);
    runSql(`update public.feature_flags set is_enabled = false where key = 'waitlist';`);
    try {
      for (const country of ['GB', 'XX']) {
        await openSignUpFrom(page, country, '/sign-up');
        await expect(page.getByRole('button', { name: 'Create account' })).toBeVisible();
        await expect(page).toHaveURL(/\/sign-up$/);
      }
    } finally {
      setPublicSignUp(false);
      // The waiting list is off since OPEN-SIGNUP, as the migrations leave it.
      runSql(`update public.feature_flags set is_enabled = false where key = 'waitlist';`);
    }
  });

  test('once public, an under-16 in Australia is refused and nothing is kept (Q19)', async ({
    page,
  }) => {
    const address = `country-au-${Date.now()}@example.com`;
    setPublicSignUp(true);
    // is_open follows the market's status (S1-E11-05), so open it the way staff would.
    runSql(
      `update public.markets set status = 'open', legal_check = 'done' where country_code = 'AU';`,
    );
    try {
      await openSignUpFrom(page, 'AU', '/sign-up');
      await fillSignUp(page, address, bornYearsAgo(14));
      await page.getByRole('button', { name: 'Create account' }).click();
      await expect(page.getByText(/isn’t open to under-16s in Australia yet/)).toBeVisible();
      expect(runSql(`select count(*) from auth.users where email = '${address}'`)).toBe('0');
    } finally {
      setPublicSignUp(false);
      runSql(
        `update public.markets set status = 'closed', legal_check = 'not_started' where country_code = 'AU';`,
      );
    }
  });
});
