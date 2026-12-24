/**
 * Reversing a decision about a suspected sexual image of a child, in a real browser (story S1-E10-29).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - the usual place to restore a picture refuses and links to "Reverse the decision";
 * - case A, the picture was fine: the moderator who decided asks, the owner finds it on Today and confirms;
 *   the picture shows, the account opens, the record is gone, and the day the police were told is logged;
 * - case B, someone else used the account: it is refused until the police report is logged; then the owner
 *   decides alone, the account opens, the picture stays removed and the record stays, marked;
 * - the case page with the form open passes axe at 390, 768 and 1440 px, in both themes and languages.
 * The database side is covered by database test 635.
 * Test data: one profile picture each on blocker (A) and blocked (B), with their cases, removed afterwards
 * (audit log rows stay: it is append-only).
 */
import { type Browser } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { expect, test } from './support/test';

const moderatorId = '00000000-0000-4000-8000-000000000010';
const reporterId = '00000000-0000-4000-8000-000000000003';

/** The two cases: whose picture, and the picture's fixed ID. */
const fineOne = {
  userId: '00000000-0000-4000-8000-000000000015',
  pictureId: 'e2e01029-0000-4000-8000-000000000001',
};
const stolenAccount = {
  userId: '00000000-0000-4000-8000-000000000016',
  pictureId: 'e2e01029-0000-4000-8000-000000000002',
};
const pictureIds = `'${fineOne.pictureId}', '${stolenAccount.pictureId}'`;
const userIds = `'${fineOne.userId}', '${stolenAccount.userId}'`;
const ownCases = `select id from public.cases where item_type = 'picture' and item_id in (${pictureIds})`;

/** The case about one of the pictures: its ID and reference. */
function caseOf({ pictureId }: { pictureId: string }) {
  const [id = '', reference = ''] = runSql(
    `select id || ' ' || reference from public.cases where item_type = 'picture' and item_id = '${pictureId}'`,
  ).split(' ');
  return { id, reference };
}

/** The SQL that makes the next statements run for someone who signed in just now. */
const signedInAs = (
  userId: string,
) => `select set_config('request.jwt.claims', json_build_object('sub', '${userId}',
  'role', 'authenticated', 'amr', json_build_array(json_build_object('method', 'password',
  'timestamp', extract(epoch from now())::bigint)))::text, false);`;

/** Today on the Romanian calendar, as the database counts it: "2026-12-24". It is a day ahead of UTC late in the evening. */
function romanianToday(): string {
  // Swedish dates are written year first, which is what a date field takes.
  return new Intl.DateTimeFormat('sv-SE', { timeZone: 'Europe/Bucharest' }).format(new Date());
}

/** Opens an address in English as a persona. */
async function openAs(browser: Browser, persona: SignInPersonaName, address: string) {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Removes everything this spec made, opens the accounts and puts the flags back. */
function cleanUp() {
  runSql(`
    update public.feature_flags set is_enabled = false where key = 'picture_uploads';
    update public.feature_flags set is_enabled = true where key = 'picture_check';
    delete from vault.secrets where name = 'signup_context_secret';
    delete from public.abuse_image_reversals where case_id in (${ownCases});
    delete from public.moderator_mail_threads where user_id in (${userIds});
    delete from public.safeguarding_referrals where case_id in (${ownCases});
    delete from public.abuse_image_notices where user_id in (${userIds});
    delete from public.abuse_image_evidence where user_id in (${userIds});
    delete from public.notifications where user_id in (${userIds}, '${reporterId}');
    delete from public.statements_of_reasons where case_id in (${ownCases});
    delete from public.banned_email_hashes where sanction_id in
      (select id from public.sanctions where user_id in (${userIds}));
    delete from public.sanctions where user_id in (${userIds});
    -- Case B ends the old password (S1-E10-34), so both get the personas' shared one back.
    update auth.users set banned_until = null, encrypted_password =
      (select encrypted_password from auth.users where id = '${reporterId}') where id in (${userIds});
    delete from public.moderated_items where item_id in (${pictureIds}) or user_id in (${userIds});
    delete from public.case_actions where case_id in (${ownCases});
    delete from public.reports where item_id in (${pictureIds});
    update public.picture_checks set case_id = null where id in (${pictureIds});
    delete from public.cases where id in (${ownCases});
    delete from public.picture_checks where id in (${pictureIds});
    delete from public.rate_limit_events where user_id = '${reporterId}';
    update public.profiles set locale = 'ro' where handle in ('moderator', 'owner');`);
}

/** Uploads, reports and decides one picture, as the case page's button does. */
function decideAsAbuse({ userId, pictureId }: { userId: string; pictureId: string }) {
  runSql(`
    insert into public.picture_checks (id, user_id, bucket, path, kind)
      values ('${pictureId}', '${userId}', 'avatars', 'e2e-reverse/${pictureId}.png', 'avatar');
    ${signedInAs(reporterId)}
    select public.report_item('picture', '${pictureId}', 'child_sexual_content');
    ${signedInAs(moderatorId)}
    with payload as (select jsonb_build_object('purpose', 'abuse_image', 'pictureId', '${pictureId}',
      'fileSha256', repeat('c', 64), 'issuedAt', extract(epoch from now())::bigint)::text as body)
    select public.admin_reject_abuse_image((${ownCases} and item_id = '${pictureId}'), 'A drawing.',
      'We removed it.', 'We closed the account.', 'Clear case.', body,
      encode(extensions.hmac(body, 'local-e2e-signup-secret', 'sha256'), 'hex')) from payload;`);
}

/** What the database says about the account, the picture and the record after a decision. */
function stateOf({ userId, pictureId }: { userId: string; pictureId: string }) {
  return runSql(`select concat_ws(', ',
    case when (public.active_sanction('${userId}', 'ban')).id is null then 'open' else 'closed' end,
    case when public.is_moderated_away('picture', '${pictureId}') then 'removed' else 'shown' end,
    coalesce((select 'record ' || coalesce(reversal_outcome, 'stands') from public.abuse_image_evidence
      where picture_id = '${pictureId}'), 'no record'))`);
}

test.describe('reversing a decision about a suspected image (S1-E10-29)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    runSql(`
      update public.feature_flags set is_enabled = true where key = 'picture_uploads';
      update public.feature_flags set is_enabled = false where key = 'picture_check';
      select vault.create_secret('local-e2e-signup-secret', 'signup_context_secret');`);
    decideAsAbuse(fineOne);
    decideAsAbuse(stolenAccount);
    // Picture A's file is still there, because the delete failed; and the police already have the report.
    // A repeated run finds the file from the first one, because storage doesn't let SQL delete it.
    runSql(`insert into storage.objects (bucket_id, name, owner_id)
        values ('avatars', 'e2e-reverse/${fineOne.pictureId}.png', '${fineOne.userId}')
        on conflict do nothing;
      ${signedInAs(moderatorId)}
      select public.admin_log_referral('${caseOf(fineOne).id}', 'Police', is_police_report => true);`);
  });
  test.afterAll(cleanUp);

  for (const view of everyView(['/staff/moderation/cases/'])) {
    test(`axe: the form on the case page at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      const address = `${view.address}${caseOf(stolenAccount).id}#reverse-decision`;
      await checkScreen(page, { ...view, address });
      await page.getByRole('button', { name: /^(Reverse the decision|Anulează decizia)$/ }).click();
      await expect(page.getByRole('radio').first()).not.toBeChecked();
    });
  }

  test('case A: one person asks, another confirms, and everything about the picture is undone', async ({
    browser,
  }) => {
    const { id, reference } = caseOf(fineOne);
    expect(stateOf(fineOne)).toBe('closed, removed, record stands');

    // The moderator decided first, so the page only sends the request.
    const moderator = await openAs(browser, 'moderator', `/staff/moderation/cases/${id}`);
    const section = moderator.getByRole('region', { name: 'Reverse the decision' });
    await section.getByRole('button', { name: 'Reverse the decision' }).click();
    await section.getByRole('button', { name: 'Send for confirmation' }).click();
    await expect(section.getByText('Choose what was wrong first.')).toBeVisible();
    await section.getByRole('radio', { name: 'It was not a sexual image of a child' }).check();
    await section
      .getByRole('textbox', { name: 'Why was the decision wrong?' })
      .fill('It is a photo of a dog.');
    await section.getByRole('button', { name: 'Send for confirmation' }).click();
    await expect(section.getByText(/Nothing has changed yet/)).toBeVisible();
    await expect(section.getByRole('button', { name: 'Confirm and reverse' })).toHaveCount(0);
    await moderator.context().close();
    expect(stateOf(fineOne)).toBe('closed, removed, record stands');

    // The owner finds it on Today.
    const owner = await openAs(browser, 'owner', '/staff');
    await owner
      .getByRole('link', { name: `Case ${reference}: confirm that the decision is reversed` })
      .click();
    await expect(owner.getByRole('heading', { name: 'Reverse the decision' })).toBeFocused();
    const confirmation = owner.getByRole('region', { name: 'Reverse the decision' });
    await confirmation.getByRole('button', { name: 'Confirm and reverse the decision' }).click();
    await expect(confirmation.getByText('The picture shows again.')).toBeVisible();
    await expect(confirmation.getByText('The account works again.')).toBeVisible();
    expect(stateOf(fineOne)).toBe('open, shown, no record');

    // The police had the report, so they hear about the change.
    await confirmation.getByLabel('Day the police were told').fill(romanianToday());
    await confirmation.getByRole('button', { name: 'Save the day' }).click();
    await expect(confirmation.getByText(/The police were told on/)).toBeVisible();
    await owner.context().close();
  });

  test('case B: the account opens, the picture stays removed and the record stays', async ({
    browser,
  }) => {
    const { id } = caseOf(stolenAccount);
    const owner = await openAs(browser, 'owner', `/staff/moderation/cases/${id}#reverse-decision`);
    const section = owner.getByRole('region', { name: 'Reverse the decision' });
    await section.getByRole('button', { name: 'Reverse the decision' }).click();
    await section
      .getByRole('radio', { name: 'It was one, but someone else used the account' })
      .check();
    await section
      .getByRole('textbox', { name: 'Why was the decision wrong?' })
      .fill('The password was stolen.');
    // The police have no report yet, so the page says so and the database refuses.
    await expect(section.getByText(/^Report the image to the police first/)).toBeVisible();
    await section.getByRole('button', { name: 'Reverse the decision now' }).click();
    await expect(section.getByText(/^The police come first/)).toBeVisible();
    expect(stateOf(stolenAccount)).toBe('closed, removed, record stands');
    runSql(`${signedInAs(moderatorId)}
      select public.admin_log_referral('${id}', 'Police', is_police_report => true);`);
    await section.getByRole('button', { name: 'Reverse the decision now' }).click();
    await expect(section.getByText('The picture stays removed.')).toBeVisible();
    await expect(section.getByText('The account works again.')).toBeVisible();
    await expect(section.getByText(/^Tell the police today/)).toBeVisible();
    await owner.context().close();
    expect(stateOf(stolenAccount)).toBe('open, removed, record other_uploader');
    expect(
      runSql(`select body from public.moderator_mail_messages join public.moderator_mail_threads
        on moderator_mail_threads.id = moderator_mail_messages.thread_id
        where moderator_mail_threads.user_id = '${stolenAccount.userId}'`),
    ).toMatch(/parola|password/);
  });
});
