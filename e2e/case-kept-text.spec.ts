/**
 * The text a case keeps, on the case page and in the statement of reasons, in a real browser (story
 * S1-E10-40).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - while the switch keep_reported_text is off, a case page shows no "Text when it was reported";
 * - with the switch on, a person changes a bio after a report: the moderator reads both texts, picks the
 *   words the decision is about, and the person reads them with their day under Reports and decisions;
 * - the page passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: the seed persona teacher; the bio, the report, the case and the decision go afterwards.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const reportedBio = 'A cruel line about a classmate.';
const newBio = 'I teach and I read.';

/** Turns the switch on or off. */
function setKeeping(isOn: boolean): void {
  runSql(`update public.feature_flags set is_enabled = ${isOn} where key = 'keep_reported_text';`);
}

/** Gives the teacher's profile a bio. */
function setBio(words: string): void {
  runSql(`update public.profiles set bio = '${words}' where handle = 'teacher';`);
}

/** Reports the teacher's profile and returns the address of its case. */
async function reportTeacher(): Promise<string> {
  const { client } = await signInPersona('adult_writer');
  const { error } = await client.rpc('report_item', {
    item_type: 'profile',
    item_reference: 'teacher',
    reason: 'harassment',
  });
  expect(error).toBeNull();
  const caseId = runSql(
    `select cases.id from public.cases join public.profiles on profiles.id = cases.item_id
     where profiles.handle = 'teacher' and cases.status = 'open'`,
  );
  return `/staff/moderation/cases/${caseId}`;
}

/** Takes away every case about the teacher's profile, with its report, decision and warning. */
function removeCases(): void {
  runSql(`
    update public.profiles set locale = 'en' where handle in ('moderator', 'teacher');
    create temp table gone as select cases.id from public.cases
      join public.profiles on profiles.id = cases.item_id where profiles.handle = 'teacher';
    delete from public.statements_of_reasons where case_id in (select id from gone);
    delete from public.sanctions where case_id in (select id from gone);
    select public.delete_moderation_case(id) from gone;
    drop table gone;`);
}

test.describe('the text a case keeps (S1-E10-40)', () => {
  test.describe.configure({ mode: 'serial' });

  /** The case about the changed bio, for the tests after it is made. */
  let caseAddress = '';

  test.beforeAll(() => {
    removeCases();
    setBio(reportedBio);
  });

  test.beforeEach(async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  });

  test.afterAll(() => {
    setKeeping(false);
    removeCases();
    setBio('');
    runSql(`update public.profiles set locale = 'ro' where handle in ('moderator', 'teacher');`);
  });

  test('nothing new shows while the switch is off', async ({ page }) => {
    setKeeping(false);
    const olderCase = await reportTeacher();
    await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
    await page.goto(olderCase);
    await expect(page.getByRole('heading', { name: 'Decision', exact: true })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Text when it was reported' })).toHaveCount(0);
    await expect(page.getByRole('heading', { name: 'Text now' })).toHaveCount(0);
    removeCases();
  });

  test('with the switch on, a change after the report keeps the reported text', async () => {
    setKeeping(true);
    caseAddress = await reportTeacher();
    setBio(newBio);
    expect(runSql(`select count(*) from public.case_kept_texts`)).toBe('1');
  });

  for (const view of everyView(['/case'])) {
    test(`axe: both texts at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'moderator';`);
      await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
      await checkScreen(page, { ...view, address: caseAddress }, async (opened) => {
        await opened
          .getByText(view.language === 'en' ? 'Warn' : 'Avertizează', { exact: true })
          .click();
        await expect(opened.getByText(reportedBio)).toBeVisible();
        await expect(opened.getByText(newBio)).toBeVisible();
      });
    });
  }

  test('a moderator reads both texts and the person reads which words it is about', async ({
    page,
  }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
    // Step 1: the case page has the reported text and the text of now.
    await useSessionInBrowser(page.context(), (await signInPersona('moderator')).session);
    await page.goto(caseAddress);
    await expect(page.getByRole('heading', { name: 'Text when it was reported' })).toBeVisible();
    await expect(page.getByText('Changed after the report')).toBeVisible();
    await expect(page.getByText(reportedBio)).toBeVisible();
    await expect(page.getByText(newBio)).toBeVisible();
    // Step 2: the decision names the earlier words.
    await page.getByText('Warn', { exact: true }).click();
    await page.getByLabel('Note for the case log').fill('Read both texts.');
    await page.getByLabel('What we tell the person').fill('This hurts somebody.');
    await page.getByLabel('Which text is the decision about?').selectOption({ index: 1 });
    await page.getByLabel('Words the decision is about').fill(reportedBio);
    await page.getByRole('button', { name: 'Send decision' }).click();
    await expect(page.getByText('Decision saved.').first()).toBeVisible();
    // Step 3: the person reads them with their day, and never who reported.
    await useSessionInBrowser(page.context(), (await signInPersona('teacher')).session);
    await page.goto('/my-reports');
    const decision = page.getByRole('article').first();
    await expect(decision).toContainText('This decision is about your text as it was on');
    await expect(decision).toContainText(`“${reportedBio}”`);
    await expect(decision).not.toContainText('adult_writer');
  });
});
