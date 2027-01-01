/**
 * The Teacher badge in a real browser (story S1-E2-11; Settings › Teacher badge and board
 * AdminSchools 8.9, "Verify teachers"). Setup no longer asks "Are you a teacher?" (BUGS, Robert,
 * 12 Dec 2026).
 *
 * Since S1-E2-34 (Robert, 28 Dec 2026: "No, contract first") Settings shows no form: the school
 * signs an agreement first. The forms, our server and the staff page stay, so the tests make their
 * requests the way the forms do (askByEmail, askByProof), and what follows a request stays tested.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first). Emails
 * go to the local mail catcher (Mailpit); nothing reaches a real inbox.
 * What it proves, with throwaway adult accounts:
 * - without a badge, Settings says that the school signs first, with a link to Contact us and no
 *   field, file or button (S1-E2-34);
 * - our server refuses a personal address and emails a .edu.ro address a link; opening it gives the
 *   badge, which the profile and Settings show (criteria 2 and 3);
 * - another school address waits for staff; a moderator with the teacher checks permission says
 *   "Not yet" with a reason, which the person reads in Settings (criteria 4 and 5);
 * - a proof is sent; Settings says it waits; the moderator opens it (logged), approves, and the file is
 *   gone (criteria 4 to 6);
 * - the moderator removes a badge with a reason, and Settings says so (criterion 7);
 * - Settings › Teacher badge and Verify teachers pass axe at 390, 768 and 1440 px, light and night, Romanian and
 *   English.
 * Test data: @example.com accounts and made-up school domains unique to each run, the local
 * signing secret in Vault and a 1 by 1 pixel PNG. Accounts the audit log names keep their profile
 * (audit rows are never deleted).
 */
import { type APIRequestContext, type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { waitForEmail } from './support/mailpit';
import { makeTestClient, signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount } from './support/testAccounts';

/** A number unique to this run, so its accounts and domains never meet an earlier run's. */
const stamp = Date.now() % 100_000_000;
const password = 'a long and private passphrase';

/** The accounts: one per way, one for staff's "Not yet", one kept new for axe. */
const accounts = {
  school: { email: `teach-edu-${stamp}@example.com`, handle: `teach_edu_${stamp}` },
  other: { email: `teach-other-${stamp}@example.com`, handle: `teach_other_${stamp}` },
  proof: { email: `teach-proof-${stamp}@example.com`, handle: `teach_proof_${stamp}` },
  axe: { email: `teach-axe-${stamp}@example.com`, handle: `teach_axe_${stamp}` },
};
type Account = (typeof accounts)[keyof typeof accounts];

/** The school addresses: a .edu.ro one, trusted at once, and one staff must check. */
const trustedAddress = `ana.pop@liceul-${stamp}.edu.ro`;
const otherAddress = `ion.ilie@scoala-${stamp}.example.com`;

/** A 1 by 1 pixel PNG, standing in for a photo of a staff card. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

/**
 * Makes an adult account; with isNew, its setup steps are still due, as after sign-up.
 *
 * @param account - its email and username
 * @param isNew - whether onboarding is still to do
 */
function createAdult(account: Account, isNew: boolean) {
  createTestAccount(account.email, password, account.handle);
  if (!isNew) return;
  runSql(`update public.profiles set onboarded_at = null where handle = '${account.handle}';`);
}

/**
 * Signs an account in, for the test itself.
 *
 * @returns the client acting as the account, and its session
 */
async function signIn(account: Account) {
  const client = makeTestClient();
  const { data, error } = await client.auth.signInWithPassword({ email: account.email, password });
  if (error !== null || data.session === null) throw new Error('Could not sign the account in');
  return { client, session: data.session };
}

/**
 * Asks for a link to a school address, as SchoolEmailWay does while it is open.
 *
 * @returns our server's answer
 */
async function askByEmail(request: APIRequestContext, account: Account, schoolEmail: string) {
  const { session } = await signIn(account);
  return request.post('/api/teacher-check/link', {
    headers: { Authorization: `Bearer ${session.access_token}` },
    data: { schoolEmail, language: 'en' },
  });
}

/**
 * Sends a proof, as ProofWay does while it is open: the file into the private bucket under a random
 * name, then the request for staff.
 */
async function askByProof(account: Account) {
  const { client } = await signIn(account);
  const proofPath = `${crypto.randomUUID()}.png`;
  const stored = await client.storage
    .from('teacher-proofs')
    .upload(proofPath, tinyPng, { contentType: 'image/png' });
  expect(stored.error).toBeNull();
  const { error } = await client.rpc('submit_teacher_proof', { proof_path: proofPath });
  expect(error).toBeNull();
}

/** Expects Settings › Teacher badge to say that the school signs first, and to ask for nothing. */
async function expectSchoolSignsFirst(page: Page) {
  const section = page.getByRole('region', { name: 'Teacher badge' });
  await expect(section.getByText(/after the school has signed an agreement with us/)).toBeVisible();
  await expect(section.getByRole('link', { name: /^Write to us/ })).toHaveAttribute(
    'href',
    '/contact',
  );
  await expect(section.locator('input, button')).toHaveCount(0);
}

/**
 * Opens an address in a new browser signed in as an account, in English.
 *
 * @returns the page
 */
async function openAs(browser: Browser, account: Account, address: string): Promise<Page> {
  const { session } = await signIn(account);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Opens Verify teachers signed in as the moderator (who holds the teacher checks permission in the
 * seed), in English.
 *
 * @returns the page
 */
async function openAsModerator(browser: Browser): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('moderator')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/staff/schools/teachers');
  await expect(page.getByRole('heading', { level: 1, name: 'Verify teachers' })).toBeVisible();
  return page;
}

/** One account's waiting request card on Verify teachers (not its row in the Teachers list). */
function requestCard(page: Page, account: Account) {
  return page
    .getByRole('listitem')
    .filter({ hasText: `@${account.handle}` })
    .filter({ hasText: 'How the school confirmed' });
}

/** Removes what the run left that can go. */
function cleanUp() {
  for (const account of Object.values(accounts)) {
    runSql(`
      delete from public.teacher_checks where user_id in (select id from public.profiles where handle = '${account.handle}');
      delete from public.notifications where user_id in (select id from public.profiles where handle = '${account.handle}');
      delete from public.consents where user_id in (select id from auth.users where email = '${account.email}');
      delete from public.profiles where handle = '${account.handle}'
        and id not in (select user_id from public.audit_log where user_id is not null)
        and id not in (select target_user_id from public.audit_log where target_user_id is not null);
      delete from auth.users where email = '${account.email}' and id not in (select id from public.profiles);`);
  }
  runSql(`update public.profiles set locale = 'ro' where handle = 'moderator';`);
}

test.describe('the Teacher badge (S1-E2-11)', () => {
  test.describe.configure({ mode: 'serial' });

  test.beforeAll(() => {
    // The link's signing secret, as on staging (ADR 0011's pattern), the same as playwright.config.
    runSql(`
      select vault.create_secret('local-e2e-teacher-secret', 'teacher_check_secret')
        where not exists (select 1 from vault.secrets where name = 'teacher_check_secret');
      select vault.update_secret(id, 'local-e2e-teacher-secret') from vault.secrets where name = 'teacher_check_secret';
      update public.profiles set locale = 'en' where handle = 'moderator';`);
    createAdult(accounts.school, false);
    createAdult(accounts.other, false);
    createAdult(accounts.proof, false);
    createAdult(accounts.axe, false);
  });

  test.afterAll(cleanUp);

  test('without a badge, Settings says the school signs first and shows no form', async ({
    browser,
  }) => {
    const page = await openAs(browser, accounts.axe, '/settings#teacher-badge');
    await expectSchoolSignsFirst(page);
  });

  test('a confirmed .edu.ro address gives the badge', async ({ browser, request }) => {
    // A personal address is refused before anything is sent (criterion 2).
    const refused = await askByEmail(request, accounts.school, 'ana.pop@gmail.com');
    expect(refused.ok()).toBe(false);
    expect((await askByEmail(request, accounts.school, trustedAddress)).ok()).toBe(true);
    const page = await openAs(browser, accounts.school, '/settings#teacher-badge');

    // The emailed link gives the badge at once for .edu.ro (criterion 3); only the domain is kept.
    const email = await waitForEmail(trustedAddress, 15_000);
    const path = /\/teacher-check\/confirm#[A-Za-z0-9_-]+/.exec(email.Text)?.[0];
    if (path === undefined) throw new Error('The email has no confirmation link.');
    await page.goto(path);
    await expect(
      page.getByRole('heading', { level: 2, name: 'Teacher badge added' }),
    ).toBeVisible();
    expect(
      runSql(`select school_domain from public.teacher_checks
        where user_id = (select id from public.profiles where handle = '${accounts.school.handle}');`).trim(),
    ).toBe(`liceul-${stamp}.edu.ro`);
    await page.goto(`/u/${accounts.school.handle}`);
    await expect(page.getByText('Teacher', { exact: true })).toBeVisible();

    // With the badge, Settings says since when, and nothing about an agreement (S1-E2-34).
    await page.goto('/settings#teacher-badge');
    await expect(page.getByText(/You’ve had the Teacher badge since/)).toBeVisible();
    await expect(page.getByText(/after the school has signed an agreement/)).toHaveCount(0);
  });

  test('another school address waits for staff, and "Not yet" shows its reason', async ({
    browser,
    request,
  }) => {
    expect((await askByEmail(request, accounts.other, otherAddress)).ok()).toBe(true);
    const page = await openAs(browser, accounts.other, '/settings#teacher-badge');
    const email = await waitForEmail(otherAddress, 15_000);
    const path = /\/teacher-check\/confirm#[A-Za-z0-9_-]+/.exec(email.Text)?.[0] ?? '';
    await page.goto(path);
    await expect(
      page.getByRole('heading', { level: 2, name: 'School address confirmed' }),
    ).toBeVisible();

    const staff = await openAsModerator(browser);
    const card = requestCard(staff, accounts.other);
    await expect(card.getByText(`scoala-${stamp}.example.com`)).toBeVisible();
    await card.getByRole('button', { name: 'Not yet' }).click();
    await card
      .getByRole('textbox', { name: 'Why not yet (they will read it)' })
      .fill('The school signs an agreement with us first.');
    await card.getByRole('button', { name: 'Send “Not yet”' }).click();
    await expect(card).toHaveCount(0);

    await page.goto('/settings#teacher-badge');
    await expect(page.getByText(/The school signs an agreement with us first/)).toBeVisible();
    // No form is open, so nothing says "Try again" (S1-E2-34).
    await expect(page.getByText(/Try again/)).toHaveCount(0);
    await expectSchoolSignsFirst(page);
  });

  test('a proof is opened by staff, approved, and then deleted', async ({ browser }) => {
    await askByProof(accounts.proof);
    const page = await openAs(browser, accounts.proof, '/settings#teacher-badge');
    // A waiting request still shows as waiting, and asks for nothing more.
    const section = page.getByRole('region', { name: 'Teacher badge' });
    await expect(section.getByText('Teacher badge · pending')).toBeVisible();
    await expect(section.locator('input, button')).toHaveCount(0);

    const staff = await openAsModerator(browser);
    const card = requestCard(staff, accounts.proof);
    // Nobody decides on a file they haven't opened.
    await expect(card.getByRole('button', { name: 'Approve teacher' })).toBeDisabled();
    const popup = staff.waitForEvent('popup');
    await card.getByRole('button', { name: 'Open the proof' }).click();
    await (await popup).close();
    const proofName = runSql(`select proof_path from public.teacher_checks
      where user_id = (select id from public.profiles where handle = '${accounts.proof.handle}')
        and status = 'waiting_for_staff';`).trim();
    await card.getByRole('button', { name: 'Approve teacher' }).click();
    await card
      .getByRole('textbox', { name: 'Note for the teacher (they will read it)' })
      .fill('Your staff card checks out. Welcome!');
    await card.getByRole('button', { name: 'Approve and give the badge' }).click();
    await expect(card).toHaveCount(0);

    // The proof is gone (criterion 6) and it was logged twice as a sensitive read:
    // when staff opened it and again right before it was deleted (S1-E2-25).
    expect(
      runSql(`select count(*) from storage.objects
        where bucket_id = 'teacher-proofs' and name = '${proofName}';`).trim(),
    ).toBe('0');
    expect(
      runSql(`select count(*) from public.audit_log where action = 'sensitive_read.teacher_proof_opened'
        and target_user_id = (select id from public.profiles where handle = '${accounts.proof.handle}');`).trim(),
    ).toBe('2');
    // The person's page is still open on Settings, so it is loaded again to read the decision.
    await page.reload();
    await expect(page.getByText(/You’ve had the Teacher badge since/)).toBeVisible();
  });

  test('a moderator removes a badge and the teacher reads why', async ({ browser }) => {
    const staff = await openAsModerator(browser);
    const teachers = staff.getByRole('region', { name: 'Teachers' });
    const row = teachers.getByRole('listitem').filter({ hasText: `@${accounts.proof.handle}` });
    await row.getByRole('button', { name: 'Remove badge' }).click();
    await row
      .getByRole('textbox', { name: 'Why the badge is removed (the teacher will read it)' })
      .fill('The school told us you no longer teach there.');
    await row.getByRole('button', { name: 'Remove badge' }).click();
    await expect(row).toHaveCount(0);

    const page = await openAs(browser, accounts.proof, '/settings#teacher-badge');
    await expect(page.getByText(/^Teacher badge removed\./)).toBeVisible();
    await expectSchoolSignsFirst(page);
    await page.goto(`/u/${accounts.proof.handle}`);
    await expect(page.getByText('Teacher', { exact: true })).toHaveCount(0);
  });

  for (const view of everyView(['/settings#teacher-badge', '/staff/schools/teachers'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
      page,
    }) => {
      if (view.address === '/staff/schools/teachers') {
        runSql(
          `update public.profiles set locale = '${view.language}' where handle = 'moderator';`,
        );
        const context = page.context();
        await useSessionInBrowser(context, (await signInPersona('moderator')).session);
        await checkScreen(page, view);
        runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
        return;
      }
      // Settings › Teacher badge: the account's own language wins (S1-E1-04).
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = '${accounts.axe.handle}';`,
      );
      const settings = await openAs(browser, accounts.axe, view.address);
      await checkScreen(settings, view);
    });
  }
});
