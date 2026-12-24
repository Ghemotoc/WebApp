/**
 * The Translate button of a case page in a real browser (story S1-E18-04).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - while the switch case_translation is off, a case page has no Translate button;
 * - with the setting reports_read_in_firefox on (S1-E18-22), a moderator says that they read the case in
 *   Firefox, and the case then says that a ban needs a second yes;
 * - with the switch on, a moderator presses it and reads the original, the English and the Romanian
 *   text, with the line that a machine made them, and the case then says that a ban needs a second yes;
 * - the translated case passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Locally and in CI a stand-in translates (docs/mocks.md), so no text leaves the machine.
 * Test data: seed personas; the report made here is removed and the switch goes off afterwards.
 */
import type { Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** What the reporter wrote: the only text of a reported profile without a bio. */
const reporterNote = 'Texten under profilen är reklam för en uppsatstjänst.';

/** Turns the switch on or off. */
function setTranslation(isOn: boolean): void {
  runSql(`update public.feature_flags set is_enabled = ${isOn} where key = 'case_translation';`);
}

/** Turns the setting that staff read reports in Firefox on or off (S1-E18-22). */
function setFirefoxReading(isOn: boolean): void {
  runSql(
    `update public.feature_flags set is_enabled = ${isOn} where key = 'reports_read_in_firefox';`,
  );
}

/** Signs the moderator in, with the account in the language of the test. */
async function signInModerator(page: Page, language: string): Promise<void> {
  // The account's language wins over the browser's (S1-E1-04), so it is set before the page opens.
  runSql(`update public.profiles set locale = '${language}' where handle = 'moderator';`);
  await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
}

test.describe('translation of a case (S1-E18-04)', () => {
  test.describe.configure({ mode: 'serial' });
  /** The report made here, and the address of its case. */
  let reference = '';
  let caseAddress = '';

  test.beforeAll(async () => {
    const { client } = await signInPersona('adult_writer');
    const { data, error } = await client.rpc('report_item', {
      item_type: 'profile',
      item_reference: 'teacher',
      reason: 'spam',
      details: reporterNote,
    });
    expect(error).toBeNull();
    reference = data?.[0]?.report_reference ?? '';
    const caseId = runSql(`select id from public.cases where reference = '${reference}'`);
    caseAddress = `/staff/moderation/cases/${caseId}`;
  });

  test.afterAll(() => {
    setTranslation(false);
    setFirefoxReading(false);
    runSql(`
      delete from public.case_actions where case_id in (select id from public.cases where reference = '${reference}');
      delete from public.reports where reference = '${reference}';
      delete from public.cases where reference = '${reference}';
      update public.profiles set locale = 'ro' where handle in ('moderator', 'owner');`);
  });

  test('there is no Translate button while the switch is off', async ({ page }) => {
    await signInModerator(page, 'en');
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto(caseAddress);
    await expect(page.getByText(reporterNote).first()).toBeVisible();
    await expect(page.getByRole('button', { name: 'Translate' })).toHaveCount(0);
  });

  test('a moderator says that they read the case in Firefox', async ({ page }) => {
    setFirefoxReading(true);
    await signInModerator(page, 'en');
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto(caseAddress);
    await page.getByRole('button', { name: 'I read this in Firefox' }).click();
    await expect(page.getByRole('button', { name: 'I read this in Firefox' })).toHaveCount(0);
    // The case page now says that a ban waits for a second yes, as after a translation.
    await expect(page.getByText('“Ban” needs a second yes').first()).toBeAttached();
    expect(
      runSql(`select translated_at is not null from public.cases where reference = '${reference}'`),
    ).toBe('t');
    // The next test starts from a case that nobody has read yet.
    runSql(`update public.cases set translated_at = null where reference = '${reference}'`);
    setFirefoxReading(false);
  });

  test('with the switch on, the original stands beside both translations', async ({ page }) => {
    setTranslation(true);
    await signInModerator(page, 'en');
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto(caseAddress);
    await page.getByRole('button', { name: 'Translate' }).click();
    // The stand-in writes the language in front of the text instead of translating it.
    const translation = page.getByRole('region', { name: 'Translation' });
    await expect(translation.getByText(`[en] ${reporterNote}`)).toBeVisible();
    await expect(translation.getByText(`[ro] ${reporterNote}`)).toBeVisible();
    await expect(translation.getByText('A machine made these translations.')).toBeVisible();
    await expect(page.getByText('“Ban” needs a second yes').first()).toBeAttached();
  });

  for (const view of everyView(['/case'])) {
    test(`axe: a translated case at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await signInModerator(page, view.language);
      await checkScreen(page, { ...view, address: caseAddress }, async (opened) => {
        await opened
          .getByRole('button', { name: view.language === 'en' ? 'Translate' : 'Tradu' })
          .click();
        await expect(opened.getByText(`[ro] ${reporterNote}`)).toBeVisible();
      });
    });
  }
});
