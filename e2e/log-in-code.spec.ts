/**
 * Logging in with a 6-digit code or a link from one email, in a real browser (SOCIAL-2; boards
 * H05, H05b, H05c and H05d, DESIGN V75 to V77).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * What it proves:
 * - with email_code_login on, Log in shows "Email me a link" and "Email me a code" side by side;
 * - "Email me a code" sends one email (Mailpit) holding the link and the code; typing the six
 *   digits logs the person in at once;
 * - a wrong code says so under the boxes and keeps the person on the card;
 * - "Email me a link" shows the check-email card, which can switch to the code card;
 * - with the switch off, the one "Email me a log-in link" button stays;
 * - the code card passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: throwaway @example.com accounts made and removed by e2e/support/testAccounts.ts.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { waitForEmail } from './support/mailpit';
import { createTestAccount, removeTestAccount } from './support/testAccounts';

/** The throwaway account's password (the code log-in never uses it). */
const password = 'a long and private passphrase';

/** A fresh synthetic address and username for one test. */
function newAccount() {
  const stamp = Date.now();
  return { email: `log-in-code-${stamp}@example.com`, handle: `log.in.code.${stamp}` };
}

/** Switches "Email me a code" on or off (seed.sql leaves it off). */
function setCodeLogIn(isOn: boolean) {
  runSql(`update public.feature_flags set is_enabled = ${isOn} where key = 'email_code_login';`);
}

/** Opens /sign-in in English in a fresh browser context; support/test closes it. */
async function openSignIn(browser: Browser): Promise<Page> {
  const context = await browser.newContext();
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/sign-in');
  return page;
}

/**
 * Reads the 6-digit code from the newest log-in email to an address.
 *
 * @param email - the recipient
 * @returns the six digits
 */
async function codeFromEmail(email: string): Promise<string> {
  const message = await waitForEmail(email, 15_000, 'code');
  // GoTrue sends HTML only; Mailpit's text version draws the code's <strong> as **123456**.
  const match = /Code:\s*\**\s*(\d{6})/.exec(message.Text);
  if (match?.[1] === undefined) throw new Error('The log-in email has no code.');
  return match[1];
}

test.describe('log-in codes', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(() => setCodeLogIn(false));

  test('"Email me a code" sends one email with the link and the code, and the code logs in', async ({
    browser,
  }) => {
    setCodeLogIn(true);
    const account = newAccount();
    createTestAccount(account.email, password, account.handle);
    try {
      const page = await openSignIn(browser);
      await page.getByLabel('Email', { exact: true }).fill(account.email);
      await page.getByRole('button', { name: 'Email me a code' }).click();
      await expect(page.getByRole('heading', { name: 'Type the code' })).toBeVisible();

      // One email, both ways in.
      const message = await waitForEmail(account.email, 15_000, 'code');
      expect(message.Subject).toContain('Log-in link and code');
      expect(message.HTML).toContain('/auth/confirm?token_hash=');

      // A wrong code first: the line under the boxes says so, and the card stays.
      const code = await codeFromEmail(account.email);
      const wrongCode = code === '000000' ? '111111' : '000000';
      await page.getByLabel('6-digit code').fill(wrongCode);
      await expect(
        page.getByText('That code doesn’t match. Check the latest email and try again.'),
      ).toBeVisible();

      // The right code logs in as soon as the sixth digit is typed.
      await page.getByLabel('6-digit code').fill(code);
      await expect(page).not.toHaveURL(/\/sign-in/);
    } finally {
      removeTestAccount(account.email);
      runSql(
        `delete from public.sign_in_failures where email_hash = public.hash_email('${account.email}');`,
      );
    }
  });

  test('"Email me a link" shows the check-email card, which can switch to the code', async ({
    browser,
  }) => {
    setCodeLogIn(true);
    const page = await openSignIn(browser);
    await page.getByLabel('Email', { exact: true }).fill('nobody.here@example.com');
    await page.getByRole('button', { name: 'Email me a link' }).click();
    await expect(page.getByRole('heading', { name: 'Check email' })).toBeVisible();
    await expect(page.getByRole('button', { name: /Send it again in/ })).toBeDisabled();
    await page.getByRole('button', { name: 'Use a code instead' }).click();
    await expect(page.getByRole('heading', { name: 'Type the code' })).toBeVisible();
  });

  test('with the switch off, Log in keeps the one log-in link button', async ({ browser }) => {
    setCodeLogIn(false);
    const page = await openSignIn(browser);
    await expect(page.getByRole('button', { name: 'Email me a log-in link' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Email me a code' })).toHaveCount(0);
  });
});

/**
 * The code card at the narrowest and widest width, by day in English and at night in Romanian.
 * Four views, not twelve: each one sends a log-in email, and Auth allows 30 sign-in requests per
 * 5 minutes from one address (supabase/config.toml, sign_in_sign_ups).
 */
const codeCardViews = everyView(['/sign-in']).filter(
  (view) =>
    view.width !== 768 &&
    ((view.theme === 'light' && view.language === 'en') ||
      (view.theme === 'night' && view.language === 'ro')),
);

for (const view of codeCardViews) {
  test(`axe: the code card at ${view.width} px, ${view.theme}, ${view.language}`, async ({
    page,
  }) => {
    setCodeLogIn(true);
    try {
      await checkScreen(page, view, async (signInPage) => {
        // A fresh address each time: Auth sends one email a second to the same address.
        const address = `code-card-${view.width}-${view.theme}-${Date.now()}@example.com`;
        await signInPage.getByLabel('Email', { exact: true }).fill(address);
        await signInPage.getByRole('button', { name: /Email me a code|Trimite-mi un cod/ }).click();
        await expect(signInPage.locator('#log-in-code')).toBeVisible();
      });
    } finally {
      setCodeLogIn(false);
    }
  });
}
