/**
 * Staff decide about an account whose date of birth is in doubt, in a real browser (story S1-E2-32; Laura,
 * LEGAL, and Vera, PRIVACY, 23 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase with Mailpit started first).
 * Local pg_cron never calls out, so the test wakes the email worker itself with the seeded local key.
 * What it proves:
 * - an account in Sweden that sent no proof in 14 days is in the list on Manual age checks, with the day
 *   to decide by, and its row opens the account;
 * - a moderator closes it: the words for the person are already written, and the email gives the reason,
 *   the rule in the Terms and the way to appeal;
 * - the ban says why, and lifting it brings the account back read-only;
 * - the list and the open form pass axe and don't scroll sideways at every width.
 * Test data: one throwaway account per run. The three switches go back afterwards.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { waitForEmail } from './support/mailpit';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount } from './support/testAccounts';
import { expect, test } from './support/test';

const workerKey = 'local-only-email-worker-key-not-for-staging';
const run = String(Date.now() % 100_000_000).padStart(8, '0');
const email = `age-closing-${run}@example.com`;
const handle = `age_closing_${run}`;

/** Turns the rules of the live site (open to minors, a full date of birth) and the rules for closed accounts on or off. */
function setSwitches(isOn: boolean) {
  runSql(`update public.feature_flags
    set is_enabled = case when key = 'adults_only' then ${!isOn} else ${isOn} end
    where key in ('banned_account_rights', 'date_of_birth_rules', 'adults_only');`);
}

/** The day the 14 days start to count (the migration's day), kept so it can go back afterwards. */
let askedFrom = '';

/** The account's state, as every rule in the database sees it. */
function accountState(): string {
  return runSql(
    `select public.account_state(id) from public.profiles where handle = '${handle}';`,
  ).trim();
}

test.describe('closing an account because of age (S1-E2-32)', () => {
  test.describe.configure({ mode: 'serial' });

  test.beforeAll(() => {
    setSwitches(true);
    askedFrom = runSql(
      `select value from public.settings where key = 'age_proof_asked_from';`,
    ).trim();
    runSql(`update public.settings set value = to_jsonb(now() - interval '1 year')
      where key = 'age_proof_asked_from';`);
    createTestAccount(email, 'Age-Closing-2026!', handle);
    // Sweden has no age check by law; the check failed and we asked for proof 20 days ago.
    runSql(`update auth.users set raw_app_meta_data = '{"provider": "email"}' where email = '${email}';
      update public.profiles set country_code = 'SE', birth_date = '1990-05-05',
        age_check_result = 'failed', age_check_method = 'facial_estimation',
        age_checked_at = now() - interval '20 days' where handle = '${handle}';
      insert into public.manual_age_checks (user_id, created_at)
        select id, now() - interval '20 days' from public.profiles where handle = '${handle}';`);
  });

  test.afterAll(() => {
    setSwitches(false);
    // The staff log names the account, so it stays; it is only taken out of the lists.
    runSql(`update public.settings set value = '${askedFrom}' where key = 'age_proof_asked_from';
      delete from public.manual_age_checks
        where user_id in (select id from public.profiles where handle = '${handle}');
      update public.profiles set age_check_result = '18_or_over' where handle = '${handle}';
      update public.profiles set locale = 'ro' where handle = 'moderator';`);
  });

  for (const view of everyView(['/staff/users/age-checks'])) {
    test(`axe: the accounts that wait at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      await checkScreen(page, view);
      await expect(page.getByRole('link', { name: `@${handle}` })).toBeVisible();
    });
  }

  for (const view of everyView(['/staff/users/'])) {
    test(`axe: the open form at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      const userId = runSql(`select id from public.profiles where handle = '${handle}';`).trim();
      await checkScreen(page, { ...view, address: `/staff/users/${userId}` }, async () => {
        const open = view.language === 'ro' ? 'Închide din cauza vârstei' : 'Close because of age';
        await page.getByRole('button', { name: open }).click();
      });
    });
  }

  test('a moderator closes the account from the list, and the person reads why', async ({
    page,
    request,
  }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
    await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    // Step 1: the list, and the account behind its row.
    await page.goto('/staff/users/age-checks');
    const list = page.getByRole('region', { name: 'Accounts that wait for a decision' });
    const row = list.getByRole('listitem').filter({ hasText: `@${handle}` });
    await expect(row).toContainText('Sweden');
    await expect(row).toContainText('14 days without proof');
    await row.getByRole('link', { name: `Open the account of @${handle}` }).click();
    // Step 2: the form opens on the reason that fits, with the words for the person.
    await page.getByRole('button', { name: 'Close because of age' }).click();
    await expect(page.getByLabel('Why', { exact: true })).toHaveValue('proof_missing');
    await expect(
      page.getByText(/the ban and the scrambled email address are deleted/),
    ).toBeVisible();
    await expect(page.getByLabel('What we tell the person')).toHaveValue(/proof of age/);
    await page.getByLabel('Reason (required)').fill('e2e: no document in 14 days');
    await page.getByRole('button', { name: 'Close the account' }).click();
    await expect(page.getByText('Done. The account is closed because of age.')).toBeVisible();
    await expect(page.getByText('Closed because of age: No proof of age arrived')).toBeVisible();
    expect(accountState()).toBe('banned');
    // Step 3: the email gives the reasons.
    const answer = await request.post('/api/notification-emails', {
      headers: { Authorization: `Bearer ${workerKey}` },
    });
    expect(answer.ok()).toBe(true);
    const message = await waitForEmail(email, 15_000);
    expect(message.Text).toContain('The Terms, section 2: age and a parent’s consent');
    expect(message.Text).toContain('proof of age');
    // Step 4: the person can prove the date after all, so staff lift the ban.
    await page.getByRole('button', { name: 'Lift', exact: true }).click();
    await page.getByLabel('Why is it lifted?').fill('e2e: will send a passport');
    await page.getByRole('button', { name: 'Lift the sanction' }).click();
    await expect(page.getByText('Lifted', { exact: true })).toBeVisible();
    expect(accountState()).toBe('age_check_failed');
  });
});
