/**
 * Manual age checks in a real browser (story S1-E2-08, part 08b; ADR 0010).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first). The
 * local server's /api/age-check/… always uses the Yoti stand-in, so nothing leaves the machine.
 * What it proves, for a throwaway adult account:
 * - after a failed check, the return page offers "Ask for a manual check"; asking asks for one
 *   document ("Next: one document", Send proof) and the account stays read-only (criterion 7;
 *   DIDIT-1b);
 * - the person sends a passport as proof of age and lands on "Proof received" (board H20, H22);
 * - a parent or guardian opens their private link, sees the member named by @username and says
 *   "Not for me" (board H21);
 * - a moderator sees the request on Users › Manual age checks with the year of birth and the Yoti
 *   attempts, opens the proof (a logged read) and decides "18 or over" with a reason; deciding
 *   deletes the file from Storage (criterion 8; DIDIT-1b, board S12);
 * - the person then sees "Age confirmed: 18 or over" with the method Manual check, and a
 *   notification that a person checked their age;
 * - support has no tab and is refused by the database (architecture 1.8.3);
 * - the staff page and the member's open request pass axe and fit at 390, 768 and 1440 px, in
 *   Romanian and English, light and night.
 * Test data: one @example.com account per run, and the local signing secret in Vault. The audit
 * log names the account once a moderator decides, so its profile stays (audit rows are never
 * deleted); the address and username are unique per run.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import {
  makeTestClient,
  signInPersona,
  useSessionInBrowser,
  type SignInPersonaName,
} from './support/personas';
import { createTestAccount } from './support/testAccounts';

/** A number unique to this run, so its account never meets an earlier run's. */
const stamp = Date.now() % 100_000_000;
const email = `manual-check-${stamp}@example.com`;
const handle = `manual_check_${stamp}`;
const password = 'a long and private passphrase';
/** The parent's or guardian's link token for this run; the database keeps only its SHA-256. */
const guardianToken = `e2e-guardian-${stamp}-${Math.random().toString(36).slice(2)}`;

/** A 1 x 1 PNG, the smallest picture the proof form takes. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

/** The account's proof files still in the age-proofs bucket, as a count. */
function proofFilesInStorage(): string {
  return runSql(`
    select count(*) from storage.objects
    join public.age_proof_files on objects.bucket_id = 'age-proofs'
      and objects.name = age_proof_files.object_name
    where age_proof_files.user_id in (select id from public.profiles where handle = '${handle}');`).trim();
}

/** The kind and role of the account's proof rows, one line each: role|kind. */
function proofRows(): string {
  return runSql(`
    select string_agg(concat_ws('|', role, coalesce(document_kind, '-')), ',' order by role)
    from public.age_proof_files
    where user_id in (select id from public.profiles where handle = '${handle}');`).trim();
}

/** The account's stored check, as one line of text: result|method. */
function storedCheck(): string {
  return runSql(`
    select concat_ws('|', profiles.age_check_result, coalesce(profiles.age_check_method::text, '-'))
    from public.profiles where handle = '${handle}';`).trim();
}

/**
 * Opens an address in a new browser signed in as the test account.
 *
 * @returns the page
 */
async function openAsMember(browser: Browser, address: string): Promise<Page> {
  const client = makeTestClient();
  const { data, error } = await client.auth.signInWithPassword({ email, password });
  if (error !== null || data.session === null)
    throw new Error('Could not sign the test account in');
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, data.session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Opens an address in English as a staff persona. */
async function openAsStaff(browser: Browser, persona: SignInPersonaName, address: string) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Removes what the run left that can go: open requests, attempts, sessions and, if no audit row names it, the account. */
function cleanUp() {
  // Storage refuses a direct delete unless the session says it means it (as pgTAP 502 does).
  runSql(`
    select set_config('storage.allow_delete_query', 'true', false);
    delete from storage.objects where bucket_id = 'age-proofs' and name in (
      select object_name from public.age_proof_files
      where user_id in (select id from public.profiles where handle = '${handle}'));
    delete from public.age_proof_files where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.age_proof_guardian_links where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.manual_age_checks where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.age_check_attempts where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.age_check_sessions where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.notifications where user_id in (select id from public.profiles where handle = '${handle}');
    delete from public.consents where user_id in (select id from auth.users where email = '${email}');
    delete from public.profiles where handle = '${handle}'
      and id not in (select user_id from public.audit_log)
      and id not in (select target_user_id from public.audit_log where target_user_id is not null);
    delete from auth.users where email = '${email}' and id not in (select id from public.profiles);
    update public.profiles set locale = 'ro' where handle in ('moderator', 'support');`);
}

test.describe('manual age checks (S1-E2-08b)', () => {
  test.describe.configure({ mode: 'serial' });

  test.beforeAll(() => {
    createTestAccount(email, password, handle);
    runSql(`select vault.create_secret('local-e2e-age-secret', 'age_check_secret')
      where not exists (select 1 from vault.secrets where name = 'age_check_secret');`);
  });

  test.afterAll(cleanUp);

  test('after a failed check, the person asks for a manual check', async ({ browser }) => {
    const page = await openAsMember(browser, '/age-check');
    await page.getByRole('button', { name: 'Continue with Didit' }).click();
    await expect(
      page.getByRole('heading', { name: 'Yoti stand-in: are you 18 or over?' }),
    ).toBeVisible();
    await page.getByRole('link', { name: 'Fail' }).click();
    await expect(page.getByRole('heading', { name: 'Couldn’t confirm the age' })).toBeVisible();
    await page.getByRole('button', { name: 'Ask for a manual check' }).click();
    // An open manual check asks for one document (DIDIT-1b, board H10b).
    await expect(page.getByText('Next: one document')).toBeVisible();
    await expect(page.getByRole('link', { name: 'Send proof' })).toBeVisible();
    // The page names the 14 days (Terms section 2; S1-E2-29).
    await expect(page.getByText(/Send it within 14 days, or we delete the account/)).toBeVisible();
    // A check that failed on Yoti's side isn't a face that disagreed with the date of birth.
    await expect(page.getByRole('heading', { name: 'Age not confirmed' })).toHaveCount(0);
    // Asking changes no result: the account stays read-only until a person decides.
    expect(storedCheck()).toBe('failed|facial_estimation');
    // The start page shows the open request too, and no second "Ask" button.
    await page.goto('/age-check');
    await expect(page.getByText('Next: one document')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Ask for a manual check' })).toHaveCount(0);
  });

  test('the person sends a passport as proof of age', async ({ browser }) => {
    const page = await openAsMember(browser, '/age-check');
    await page.getByRole('link', { name: 'Send proof' }).click();
    await expect(page).toHaveURL(/\/age-check\/proof$/);
    await expect(page.getByRole('radio', { name: /Own ID/ })).toBeChecked();
    await page.getByRole('combobox', { name: 'Document' }).selectOption('passport');
    await page
      // Exact: the "What happens to the file" tip button also has "the file" in its name.
      .getByLabel('The file', { exact: true })
      .setInputFiles({ name: 'passport.png', mimeType: 'image/png', buffer: tinyPng });
    await page.getByRole('button', { name: 'Send proof' }).click();
    await expect(page).toHaveURL(/\/age-check\/proof\/sent$/);
    await expect(page.getByText('Proof received', { exact: true })).toBeVisible();
    expect(proofRows()).toBe('own_document|passport');
    expect(proofFilesInStorage()).toBe('1');
    // Still read-only: sending proof decides nothing.
    expect(storedCheck()).toBe('failed|facial_estimation');
  });

  test('a parent or guardian opens the link and says it isn’t for them', async ({ browser }) => {
    // The link the server would email (only its SHA-256 is stored), tied to the open check.
    runSql(`
      insert into public.age_proof_guardian_links
        (user_id, manual_age_check_id, guardian_email, language, token_hash, expires_at)
      select profiles.id, manual_age_checks.id, 'guardian-${stamp}@example.com', 'en',
        encode(extensions.digest('${guardianToken}', 'sha256'), 'hex'), now() + interval '14 days'
      from public.profiles
      join public.manual_age_checks on manual_age_checks.user_id = profiles.id
        and manual_age_checks.status = 'open'
      where profiles.handle = '${handle}';`);
    const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
    const page = await context.newPage();
    await page.goto(`/age-check/guardian#${guardianToken}`);
    // Named by @username, never a real name (Robert, 11 Dec 2026).
    await expect(page.getByRole('heading', { name: `Proof of age for @${handle}` })).toBeVisible();
    await expect(page.getByText('Show both whole documents, nothing covered.')).toBeVisible();
    await page.getByRole('button', { name: 'Not for me' }).click();
    await expect(page.getByRole('heading', { name: 'Thank you' })).toBeVisible();
    const status = runSql(`select status from public.age_proof_guardian_links
      where token_hash = encode(extensions.digest('${guardianToken}', 'sha256'), 'hex');`).trim();
    expect(status).toBe('declined');
    await context.close();
  });

  test('support has no tab and is refused', async ({ browser }) => {
    const page = await openAsStaff(browser, 'support', '/staff/users/age-checks');
    await expect(
      page.getByText('Only the owner, admins and moderators handle manual age checks.'),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Manual age checks' })).toHaveCount(0);
    await expect(page.getByRole('heading', { name: `@${handle}` })).toHaveCount(0);
  });

  test('a moderator sees the request and confirms 18 or over', async ({ browser }) => {
    const page = await openAsStaff(browser, 'moderator', '/staff/users');
    await page.getByRole('link', { name: 'Manual age checks' }).click();
    await expect(page).toHaveURL(/\/staff\/users\/age-checks$/);
    const card = page.getByRole('listitem').filter({
      has: page.getByRole('heading', { name: `@${handle}` }),
    });
    // The year of birth (the one place staff see it) and the Yoti attempt.
    await expect(card.getByText(/1990/)).toBeVisible();
    await expect(card.getByText(/18 line, failed, selfie/)).toBeVisible();
    // The proof loads only when asked for, because every look is logged (board S12).
    await card.getByRole('button', { name: 'Show the proof' }).click();
    await expect(card.getByText('Passport', { exact: true })).toBeVisible();
    await expect(card.getByRole('button', { name: 'Open full size (logged)' })).toBeVisible();
    await card.getByRole('button', { name: 'Decide' }).click();
    await card.getByRole('combobox', { name: 'Decision' }).selectOption('passed_18');
    await card
      .getByRole('textbox', { name: 'Reason (the person reads it)' })
      .fill('Checked against an ID document by hand.');
    await card.getByRole('button', { name: 'Save the decision' }).click();
    await expect(page.getByRole('heading', { name: `@${handle}` })).toHaveCount(0);
    expect(storedCheck()).toBe('18_or_over|manual');
    // Deciding deleted the file and forgot its row (CLAUDE.md rule 5: kept only until staff decide).
    expect(proofFilesInStorage()).toBe('0');
    expect(proofRows()).toBe('');
  });

  test('the person sees the result and is told', async ({ browser }) => {
    const page = await openAsMember(browser, '/age-check');
    await expect(page.getByRole('heading', { name: 'Age confirmed: 18 or over' })).toBeVisible();
    await expect(page.getByText(/· Manual check/)).toBeVisible();
    await page.goto('/notifications');
    await expect(page.getByText(/checked your age by hand/)).toBeVisible();
  });

  for (const view of everyView(['/age-check', '/age-check/proof'])) {
    test(`axe: ${view.address} with an open request at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      // An open request on a failed check, so the panel shows here and a card on the staff page.
      runSql(`
        update public.profiles set locale = '${view.language}', age_check_result = 'failed',
          age_check_method = 'facial_estimation' where handle = '${handle}';
        insert into public.manual_age_checks (user_id)
          select id from public.profiles where handle = '${handle}'
          on conflict do nothing;`);
      const page = await openAsMember(browser, '/legal');
      await page.setViewportSize({ width: view.width, height: 1000 });
      await checkScreen(page, view);
    });
  }

  for (const view of everyView(['/age-check/guardian'])) {
    test(`axe: the parent's or guardian's page at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      // A fresh link a view, in the view's language (the page takes the link's language).
      const token = `${guardianToken}-${view.width}-${view.theme}-${view.language}`;
      runSql(`
        insert into public.manual_age_checks (user_id)
          select id from public.profiles where handle = '${handle}'
          on conflict do nothing;
        -- One waiting link a member: the previous view's link makes way, as a new email would.
        update public.age_proof_guardian_links set status = 'replaced'
        where status = 'sent' and user_id in (select id from public.profiles where handle = '${handle}');
        insert into public.age_proof_guardian_links
          (user_id, manual_age_check_id, guardian_email, language, token_hash, expires_at)
        select profiles.id, manual_age_checks.id, 'guardian-${stamp}@example.com', '${view.language}',
          encode(extensions.digest('${token}', 'sha256'), 'hex'), now() + interval '14 days'
        from public.profiles
        join public.manual_age_checks on manual_age_checks.user_id = profiles.id
          and manual_age_checks.status = 'open'
        where profiles.handle = '${handle}';`);
      const context = await browser.newContext();
      const page = await context.newPage();
      await checkScreen(page, { ...view, address: `/age-check/guardian#${token}` });
      await context.close();
    });
  }

  for (const view of everyView(['/staff/users/age-checks'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The account's language wins over the browser's (S1-E1-04), so it is set to the view's.
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      await checkScreen(page, view);
    });
  }
});
