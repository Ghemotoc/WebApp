/**
 * The safeguarding path in a real browser (story S1-E10-10; DSA art. 18).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a self-harm report opens a safeguarding case; the moderator with the permission sees the
 *   steps, the helplines for the person's country, downloads the evidence pack and logs a
 *   referral (criteria 1 and 2);
 * - the admin, without the permission, moves another case into safeguarding and then no longer
 *   sees it (criterion 3);
 * - "No action" offers a kind message; the person reads it in the Inbox and deletes it, and the list
 *   never shows its words; with an empty field the page asks once (S1-E10-41);
 * - a safeguarding case page passes axe at 390, 768 and 1440 px.
 * Test data: reports on the teacher persona's profile, made here and removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The teacher persona: the account the reports are about. */
const teacherId = '00000000-0000-4000-8000-000000000007';

/** Opens an address in English as a persona. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext();
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Reports the teacher's profile and returns the open case's ID. Each test reports as a different
 * person, because the same person's second report within a day only returns the first one.
 */
async function reportTeacher(
  reason: 'self_harm' | 'harassment' | 'threat_to_minor' | 'child_sexual_content',
  reporter: SignInPersonaName,
): Promise<string> {
  const { client } = await signInPersona(reporter);
  const reported = await client.rpc('report_item', {
    item_type: 'profile',
    item_reference: 'teacher',
    reason,
    details: 'e2e safeguarding',
  });
  expect(reported.error).toBeNull();
  return runSql(`select id from public.cases where user_id = '${teacherId}' and status = 'open'`);
}

/** Closes a case without the page, so the next test's report opens a case of its own. */
function closeByHand(caseId: string): void {
  runSql(
    `update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
      decided_by_user_id = '00000000-0000-4000-8000-000000000010' where id = '${caseId}'`,
  );
}

/** Removes this file's reports and cases (referrals go with their case). */
function cleanUp(): void {
  runSql(`
    delete from public.notifications where case_id in (select id from public.cases where user_id = '${teacherId}');
    delete from public.reports where case_id in (select id from public.cases where user_id = '${teacherId}');
    delete from public.case_actions where case_id in (select id from public.cases where user_id = '${teacherId}');
    delete from public.cases where user_id = '${teacherId}';
    update public.profiles set locale = 'ro' where handle in ('moderator', 'admin', 'teacher');`);
}

test.describe('safeguarding (S1-E10-10)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(cleanUp);

  test('the safeguarding moderator sees the helplines, downloads the pack and logs a referral', async ({
    browser,
  }) => {
    const caseId = await reportTeacher('self_harm', 'adult_writer');
    const page = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
    const panel = page.getByRole('region', { name: 'Safeguarding' });
    await expect(panel.getByText(/If a life is at risk, call 112 first/)).toBeVisible();
    await expect(panel.getByText(/Support contacts for the person/)).toBeVisible();

    await panel.getByRole('button', { name: 'Build the evidence pack' }).click();
    await panel.getByLabel('Why is the pack needed?').fill('The police asked for it.');
    const download = page.waitForEvent('download');
    await panel.getByRole('button', { name: 'Build and download' }).click();
    expect((await download).suggestedFilename()).toMatch(/^evidence-R-\d+\.json$/);

    await panel.getByLabel(/^Authority \(/).fill('Poliția Română');
    await panel.getByLabel('Authority’s reference (optional)').fill('DOS-123');
    await panel.getByRole('button', { name: 'Log the referral' }).click();
    await expect(panel.getByText(/Poliția Română \(DOS-123\)/)).toBeVisible();
    // The case stays open for the next test's own report, so it is closed here by hand.
    closeByHand(caseId);
  });

  test('staff send the ready message with "No action", and the person reads and deletes it', async ({
    browser,
  }) => {
    // The ready message is in the person's language, so the test sets it.
    runSql(`update public.profiles set locale = 'ro' where handle = 'teacher';`);
    const caseId = await reportTeacher('self_harm', 'pending_check');
    const page = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
    const form = page.getByRole('form', { name: 'Decision' });
    // Step 1: only "No action" offers the message.
    await form.getByText('Warn', { exact: true }).click();
    await expect(form.getByLabel('Message to the person')).toHaveCount(0);
    await form.getByText('No action', { exact: true }).click();
    await form.getByLabel(/^Note for the case log/).fill('A poem about grief.');
    await expect(form.getByText(/A message from the team replaces the usual notice/)).toBeVisible();
    // Step 2: the ready words, in the person's language, with the number of their country. For an
    // adult in Romania there is no checked helpline, so the message names none (SAFETY).
    await form.getByRole('button', { name: 'Add the ready message' }).click();
    const field = form.getByLabel('Message to the person');
    await expect(field).toHaveValue(/Nu ai greșit cu nimic.*sună acum la 112\.$/);
    await form.getByRole('button', { name: 'Send decision' }).click();
    await expect(page.getByText('A message from the team went to the person.')).toBeVisible();

    // Step 3: the person's list says only that there is a message.
    const reader = await openAs(browser, 'teacher', '/inbox');
    const row = reader.getByRole('link', { name: /You have a message from the team/ });
    await expect(row).toBeVisible();
    await expect(reader.getByText('Nu ai greșit cu nimic')).toHaveCount(0);
    // Step 4: the words show after opening it, and go for good when the person deletes them.
    await row.click();
    await expect(reader.getByRole('heading', { name: 'Message from the team' })).toBeVisible();
    await expect(reader.getByText(/Nu ai greșit cu nimic/)).toBeVisible();
    await reader.getByRole('button', { name: 'Delete message' }).click();
    await expect(reader.getByText("Delete this message? You can't get it back.")).toBeFocused();
    await reader.getByRole('button', { name: 'Delete', exact: true }).click();
    await expect(row).toHaveCount(0);
    expect(runSql(`select count(*) from public.case_messages where case_id = '${caseId}'`)).toBe(
      '0',
    );
  });

  for (const reason of ['threat_to_minor', 'child_sexual_content'] as const) {
    test(`a case about ${reason} has the empty field, without the ready message`, async ({
      browser,
    }) => {
      // The same reporter again, so the earlier report is a few days old.
      runSql(`update public.reports set created_at = created_at - interval '2 days' where case_id in
        (select id from public.cases where user_id = '${teacherId}')`);
      const caseId = await reportTeacher(reason, 'blocker');
      const page = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
      const form = page.getByRole('form', { name: 'Decision' });
      await expect(page.getByText(/Support contacts for the person/)).toBeVisible();
      await form.getByText('No action', { exact: true }).click();
      await expect(form.getByLabel('Message to the person')).toBeVisible();
      await expect(form.getByRole('button', { name: 'Add the ready message' })).toHaveCount(0);
      closeByHand(caseId);
    });
  }

  test('with an empty message the page asks once, then sends the decision without one', async ({
    browser,
  }) => {
    // The same person reports again, a day later.
    runSql(`update public.reports set created_at = created_at - interval '2 days' where case_id in
      (select id from public.cases where user_id = '${teacherId}')`);
    const caseId = await reportTeacher('self_harm', 'adult_writer');
    const page = await openAs(browser, 'moderator', `/staff/moderation/cases/${caseId}`);
    const form = page.getByRole('form', { name: 'Decision' });
    await form.getByText('No action', { exact: true }).click();
    await form.getByLabel(/^Note for the case log/).fill('Nothing to worry about.');
    await form.getByRole('button', { name: 'Send decision' }).click();
    await expect(form.getByText(/Send no message\? The person still gets a notice/)).toBeVisible();
    expect(runSql(`select status from public.cases where id = '${caseId}'`)).toBe('open');
    await form.getByRole('button', { name: 'Send without a message' }).click();
    await expect(page.getByText('Decision saved. Case and its reports closed.')).toBeVisible();
    expect(
      runSql(
        `select kind from public.notifications where case_id = '${caseId}' and user_id = '${teacherId}'`,
      ),
    ).toBe('moderation_decision');
  });

  test('the admin moves a case into safeguarding and then no longer sees it', async ({
    browser,
  }) => {
    const caseId = await reportTeacher('harassment', 'blocker');
    const page = await openAs(browser, 'admin', `/staff/moderation/cases/${caseId}`);
    await page.getByRole('button', { name: 'Move to safeguarding' }).click();
    await page
      .getByLabel('Why does it belong in safeguarding?')
      .fill('The messages are to a child.');
    await page.getByRole('button', { name: 'Move the case' }).click();
    await expect(page.getByText('No case here, or not one you can see.')).toBeVisible();
    expect(runSql(`select is_safeguarding from public.cases where id = '${caseId}'`)).toBe('t');
  });

  for (const view of everyView(['/staff/moderation/cases/safeguarding'])) {
    test(`axe: a safeguarding case at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      const caseId = runSql(
        `select id from public.cases where is_safeguarding and status = 'open' order by created_at limit 1`,
      );
      await checkScreen(page, { ...view, address: `/staff/moderation/cases/${caseId}` });
    });
  }
});
