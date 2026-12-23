/**
 * The way from a report about a picture to the step that hides it, in a real browser (stories
 * S1-E10-18 and S1-E10-20, REPORT-1).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves, with the picture check off as on the live site (PICTURES-LIVE, 18 Dec 2026):
 * - a 14-year-old reports a picture in a chapter; a moderator opens the case, sees the picture
 *   blurred and decides "Sexual image of a minor" in one press: hidden, recorded, file deleted,
 *   account closed, and the uploader isn't told before the police;
 * - the report dialog of a profile with an uploaded picture offers "The profile picture", and that
 *   report opens a picture case;
 * - a file that is not deleted yet stays on Today and the case page until any picture reviewer deletes
 *   it (S1-E10-28);
 * - the case page passes axe at 390, 768 and 1440 px, in both themes and languages.
 * The database side is covered by database test 593.
 * Test data: a published chapter and an avatar on adult_writer, removed afterwards; the account is
 * opened again (audit log rows stay: it is append-only).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { insertFromMenu } from './support/chapterEditor';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const chapterId = 'e2e01018-0000-4000-8000-000000000001';
const chapterCode = 'e2eroute';
const avatarId = 'e2e01018-0000-4000-8000-000000000002';

/** The pictures this spec made, and their cases, as SQL. */
const ownPictures = `select id from public.picture_checks where chapter_id = '${chapterId}' or id = '${avatarId}'`;
const ownCases = `select id from public.cases where item_type = 'picture' and item_id in (${ownPictures})`;

/** A 1 by 1 pixel PNG. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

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

/** Sends the open report dialog with one reason. */
async function sendReport(page: Page, reason: string) {
  const dialog = page.getByRole('dialog');
  await dialog.getByText(reason, { exact: true }).click();
  await dialog.getByRole('button', { name: 'Send report' }).click();
  await expect(dialog.getByRole('status')).toContainText('Report sent');
}

/** The one open or decided case about the chapter's picture. */
const chapterCase = () =>
  runSql(`select cases.id from public.cases join public.picture_checks on picture_checks.id = cases.item_id
    where cases.item_type = 'picture' and picture_checks.chapter_id = '${chapterId}'`);

/** Removes everything this spec made, opens the account again and puts the flags back. */
function cleanUp() {
  runSql(`
    update public.feature_flags set is_enabled = false where key = 'picture_uploads';
    update public.feature_flags set is_enabled = true where key = 'picture_check';
    delete from vault.secrets where name in ('picture_check_secret', 'signup_context_secret');
    update public.profiles set avatar_picture_id = null where avatar_picture_id = '${avatarId}';
    delete from public.safeguarding_referrals where case_id in (${ownCases});
    delete from public.abuse_image_notices where user_id = '${writerId}';
    delete from public.abuse_image_evidence where user_id = '${writerId}';
    delete from public.notifications where case_id in (${ownCases});
    delete from public.statements_of_reasons where case_id in (${ownCases});
    delete from public.banned_email_hashes where sanction_id in
      (select id from public.sanctions where user_id = '${writerId}');
    delete from public.sanctions where user_id = '${writerId}';
    update auth.users set banned_until = null where id = '${writerId}';
    delete from public.moderated_items where item_id in (${ownPictures});
    delete from public.case_actions where case_id in (${ownCases});
    delete from public.reports where item_id in (${ownPictures});
    update public.picture_checks set case_id = null where id in (${ownPictures});
    delete from public.cases where id in (${ownCases});
    delete from public.picture_checks where id in (${ownPictures});
    delete from public.jobs where payload ->> 'chapter_id' = '${chapterId}';
    delete from public.chapters where id = '${chapterId}';
    delete from public.rate_limit_events where user_id in ('${writerId}', '00000000-0000-4000-8000-000000000003');
    update public.profiles set locale = 'ro' where handle in ('adult_writer', 'kid_14_ok', 'moderator', 'admin');`);
}

test.describe('from a report about a picture to the decision (S1-E10-18)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    runSql(`
      update public.feature_flags set is_enabled = true where key = 'picture_uploads';
      update public.feature_flags set is_enabled = false where key = 'picture_check';
      select vault.create_secret('local-e2e-picture-secret', 'picture_check_secret');
      select vault.create_secret('local-e2e-signup-secret', 'signup_context_secret');
      insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
      values ('${chapterId}', '00000000-0000-4000-9000-000000000001', '${writerId}', '${chapterCode}', 1,
        'Harta', 'Bunica a desenat o hartă a dealurilor.', 6, 'draft');
      insert into public.picture_checks (id, user_id, bucket, path, kind)
      values ('${avatarId}', '${writerId}', 'avatars', 'e2e-route/avatar.png', 'avatar');
      update public.profiles set avatar_picture_id = '${avatarId}' where id = '${writerId}';`);
  });
  test.afterAll(cleanUp);

  test('a profile’s report can be about its picture, which opens a picture case', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'kid_14_ok', '/design#report');
    await page.getByRole('button', { name: 'Report @adult_writer' }).click();
    const target = page.getByRole('group', { name: 'What is it about?' });
    await expect(target.getByRole('radio', { name: 'The whole profile' })).toBeChecked();
    await target.getByRole('radio', { name: 'The profile picture' }).check();
    await sendReport(page, 'Insults');
    await page.context().close();
    expect(
      runSql(`select item_type || ' ' || (item_id = '${avatarId}')::text from public.reports
        where item_id = '${avatarId}'`),
    ).toBe('picture true');
  });

  test('a 14-year-old reports a chapter picture', async ({ browser }) => {
    // The writer adds a picture; with the check off it shows at once.
    const writer = await openAs(
      browser,
      'adult_writer',
      `/write/s/statia-meteo-seed01/c/${chapterCode}`,
    );
    await insertFromMenu(writer, 'Picture');
    const dialog = writer.getByRole('dialog', { name: 'Add a picture' });
    await dialog
      .getByLabel('Picture', { exact: true })
      .setInputFiles({ name: 'harta.png', mimeType: 'image/png', buffer: tinyPng });
    await dialog.getByRole('textbox', { name: 'Alt text' }).fill('Map of the hills');
    await dialog.getByRole('button', { name: 'Add the picture' }).click();
    await expect(dialog).toBeHidden();
    await expect
      .poll(() => runSql(`select draft_body from public.chapters where id = '${chapterId}'`))
      .toContain('Map of the hills');
    await writer.context().close();
    runSql(`select set_config('request.jwt.claims', '{"sub": "${writerId}", "role": "authenticated"}', false);
      select public.publish_chapter('${chapterCode}');`);

    const reader = await openAs(browser, 'kid_14_ok', `/s/statia-meteo-seed01/${chapterCode}`);
    await reader.getByRole('button', { name: 'Report the picture “Map of the hills”' }).click();
    // A picture has nothing else to pick between.
    await expect(reader.getByRole('group', { name: 'What is it about?' })).toHaveCount(0);
    await sendReport(reader, 'Sexual content involving a minor');
    await reader.context().close();
    expect(chapterCase()).not.toBe('');
  });

  for (const view of everyView(['/staff/moderation/cases/'])) {
    test(`axe: the reported picture’s case at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      await checkScreen(page, { ...view, address: `${view.address}${chapterCase()}` });
    });
  }

  test('a moderator opens the case and removes the picture in one press', async ({ browser }) => {
    const caseId = chapterCase();
    const page = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
    // The real step runs, but its answer says that the file stayed (S1-E10-27), so "Try again" below
    // asks the real server about a file that is already gone.
    await page.route('**/api/abuse-image', async (route) => {
      if (route.request().method() !== 'POST') return route.fallback();
      const response = await route.fetch();
      const [bucket, path] = runSql(`select bucket || ' ' || path from public.picture_checks
        where chapter_id = '${chapterId}'`).split(' ');
      const outcome = (await response.json()) as object;
      await route.fulfill({ response, json: { ...outcome, undeletedFile: { bucket, path } } });
    });
    const step = page.getByRole('region', { name: 'Sexual image of a minor' });
    await step.getByRole('button', { name: 'Sexual image of a minor' }).click();
    // Both boxes say what is missing.
    await step.getByRole('button', { name: 'Hide, record and delete' }).click();
    await expect(step.getByRole('alert').first()).toBeVisible();
    await step
      .getByRole('textbox', { name: /Describe the image in a few words for the police/ })
      .fill('A drawing of a child.');
    await step.getByRole('textbox', { name: 'Note for the team' }).fill('Clear case.');
    await step.getByRole('button', { name: 'Hide, record and delete' }).click();
    await expect(page.getByText(/the file is not deleted yet/)).toBeVisible();
    await page.getByRole('button', { name: 'Try again' }).click();
    await expect(page.getByText(/The picture is gone, the record is saved/)).toBeVisible();
    await expect(page.getByText('Report to the police today').first()).toBeVisible();
    await page.context().close();

    // The record holds the file's hash; the file is gone and the account closed.
    expect(
      runSql(`select count(*) from public.abuse_image_evidence
        where case_id = '${caseId}' and file_sha256 ~ '^[0-9a-f]{64}$'`),
    ).toBe('1');
    await expect
      .poll(() =>
        runSql(`select count(*) from storage.objects join public.picture_checks
          on picture_checks.bucket = objects.bucket_id and picture_checks.path = objects.name
          where picture_checks.chapter_id = '${chapterId}'`),
      )
      .toBe('0');
    expect(
      runSql(
        `select count(*) from public.sanctions where user_id = '${writerId}' and kind = 'ban'`,
      ),
    ).toBe('1');
    // Not told before the police.
    expect(
      runSql(
        `select count(*) from public.notifications where user_id = '${writerId}' and case_id = '${caseId}'`,
      ),
    ).toBe('0');
  });

  test('a file that is still there stays on Today until another reviewer deletes it (S1-E10-28)', async ({
    browser,
  }) => {
    // The state after a failed delete: the record is saved and Storage still lists the file.
    const caseId = chapterCase();
    runSql(`insert into storage.objects (bucket_id, name, owner_id)
      select bucket, path, user_id::text from public.picture_checks where chapter_id = '${chapterId}'`);
    const reference = runSql(`select reference from public.cases where id = '${caseId}'`);

    // The case page of the moderator who saved the record, after a reload.
    const moderator = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
    await expect(moderator.getByText(/sexual image of a minor is not deleted yet/)).toBeVisible();
    await expect(
      moderator.getByRole('button', { name: `Try again, case ${reference}` }),
    ).toBeVisible();
    await moderator.context().close();

    // Today, for an admin who reviews pictures but may not open safeguarding cases.
    const admin = await openAs(browser, 'admin', '/staff');
    await expect(admin.getByText(`Case ${reference}`, { exact: true })).toBeVisible();
    await expect(admin.getByRole('link', { name: `Case ${reference}` })).toHaveCount(0);
    await admin.getByRole('button', { name: `Try again, case ${reference}` }).click();
    await expect(admin.getByText('The file is deleted.')).toBeVisible();
    await admin.reload();
    await expect(admin.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(admin.getByText(`Case ${reference}`, { exact: true })).toHaveCount(0);
    await admin.context().close();
    expect(
      runSql(`select profiles.handle from public.audit_log join public.profiles on profiles.id = audit_log.user_id
        where audit_log.action = 'safeguarding.abuse_file_deleted' and audit_log.target_id in
          (select id::text from public.abuse_image_evidence where case_id = '${caseId}')`),
    ).toBe('admin');
  });
});
