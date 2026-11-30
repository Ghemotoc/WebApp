/**
 * The country from the connection, in a real browser (story S1-E2-10).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * What it proves:
 * - an invited adult's sign-up stores only the country code from the connection (signed by the
 *   local stand-in of our Pages Function) as the first answer of the country picker, and Settings
 *   shows "Romania" (MARKETS-1);
 * - while invite_only and adults_only are on, an invitation works from a closed country too (Q6);
 * - once sign-up is public, a country outside the markets or an unknown one still gets the sign-up
 *   form, because every country is open (Robert, 30 Nov 2026), and an under-16 in a 16-and-over
 *   country (Australia, Q19) is refused with nothing kept;
 * - the links in a "Tell me when you open here" email already sent still put the address on the
 *   list and take it off again (bundle G5, part a; joining the list ended on 30 Nov 2026 with
 *   the "not open" page, MARKETS-3);
 * - the confirm page passes axe and doesn’t scroll sideways at 390, 768 and 1440 px.
 * How the country is faked: the local server reads an X-Fake-Country header (never on Cloudflare).
 * Test data: synthetic @example.com addresses, removed afterwards; flags and markets are put back.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { memberHomeAddressPattern } from './support/homeAddress';
import { appPathFromEmail, waitForEmail } from './support/mailpit';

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

/** Fills the sign-up form. */
async function fillSignUp(page: Page, address: string, birthYear: string) {
  await page.getByLabel('Email', { exact: true }).fill(address);
  // A username from the unique address (S1-E2-04): letters, digits and dots only.
  await page
    .getByRole('textbox', { name: 'Username' })
    .fill(address.replace(/@.*/, '').replace(/[^a-z0-9]+/g, '.'));
  await page.getByLabel('Password', { exact: true }).fill('a long and private passphrase');
  await page.getByLabel('Confirm password').fill('a long and private passphrase');
  await page.getByRole('combobox', { name: 'Year of birth' }).selectOption(birthYear);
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

/** A made-up link token for the list test: hex, as the server makes them. */
const listToken = 'a1b2c3d4e5f60718293a4b5c6d7e8f90';

/**
 * Puts an address on the opening list as if it had asked before 30 Nov 2026, with the token its
 * email carried (joining from the site ended then, MARKETS-3).
 *
 * @param address - the synthetic address
 */
function putOnOpeningList(address: string) {
  runSql(`
    insert into public.opening_list (email, country_code, detected_country_code, language, token_hash)
    values ('${address}', 'GB', 'GB', 'en', public.opening_list_token_hash('${listToken}'));`);
}

/** Opens sign-up to the public (after March), or closes it again. */
function setPublicSignUp(isPublic: boolean) {
  runSql(
    `update public.feature_flags set is_enabled = ${String(!isPublic)} where key in ('invite_only', 'adults_only');`,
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
      await fillSignUp(page, address, '1990');
      await page.getByRole('button', { name: 'Create account' }).click();
      await expect(page.getByRole('status').getByText(/We sent a link/)).toBeVisible();
      expect(
        runSql(
          `select country_code from public.profiles join auth.users on users.id = profiles.id where users.email = '${address}'`,
        ),
      ).toBe('RO');

      // Confirm, then Settings shows the country.
      await page.goto(appPathFromEmail((await waitForEmail(address)).HTML));
      await page.getByRole('link', { name: 'Continue', exact: true }).click();
      await expect(page).toHaveURL(memberHomeAddressPattern);
      await page.goto('/settings');
      // The country picker started on the connection's country (MARKETS-1).
      await expect(page.getByText('Romania', { exact: true })).toBeVisible();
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
      await fillSignUp(page, address, '1990');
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
      runSql(`update public.feature_flags set is_enabled = true where key = 'waitlist';`);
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
      await fillSignUp(page, address, String(new Date().getFullYear() - 14));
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

  test('the links in a "Tell me when you open here" email confirm the address and take it off', async ({
    page,
  }) => {
    const address = `opening-gb-${Date.now()}@example.com`;
    putOnOpeningList(address);
    try {
      // The confirm link puts the address on the list.
      await page.goto(`/open-here/confirm#${listToken}`);
      // The page's main heading, so a failure names what the page said instead.
      await expect(page.getByRole('heading', { level: 1 })).toHaveText('You’re on the list');
      // The token leaves the address bar once used.
      await expect(page).toHaveURL(/\/open-here\/confirm$/);
      expect(
        runSql(
          `select (confirmed_at is not null)::text from public.opening_list where email = '${address}'`,
        ),
      ).toBe('true');

      // The remove link takes it off again (GDPR art. 7(3)).
      await page.goto(`/open-here/remove#${listToken}`);
      await expect(page.getByRole('heading', { level: 1 })).toHaveText('You’re off the list');
      expect(runSql(`select count(*) from public.opening_list where email = '${address}'`)).toBe(
        '0',
      );
    } finally {
      runSql(`delete from public.opening_list where email = '${address}';`);
    }
  });

  for (const view of everyView(['/open-here/confirm'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await page.setExtraHTTPHeaders({ 'X-Fake-Country': 'GB' });
      await checkScreen(page, view);
    });
  }
});
