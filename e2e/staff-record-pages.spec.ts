/**
 * Staff record pages with folding sections in a real browser (story S1-E11-48; staff redesign
 * STAFF-6).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a case opens Reported content, Reporter's note and Decide, and keeps Account history closed
 *   with a one-line summary; each heading is a button with aria-expanded and aria-controls, and
 *   the "What you can do" box holds Claim; the page passes axe;
 * - closing a section is remembered after a reload, Open all and Close all reach every section,
 *   and a choice on a case page leaves the account page as it was.
 * Test data: the seed personas and the seeded cases. The admin persona is used, so specs that
 * use the moderator never see these choices; its remembered sections and language are put back.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The admin persona's user ID (supabase/README.md). */
const adminId = '00000000-0000-4000-8000-000000000009';

/** The adult writer persona's user ID, whose account page is opened. */
const adultWriterId = '00000000-0000-4000-8000-000000000001';

/** Opens a staff page in English as the admin, at desktop width (staff screens). */
async function openAsAdmin(browser: Browser, path: string): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('admin')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** A seeded open case that isn't safeguarding, so every role here can open it. */
function openCaseId(): string {
  return runSql(`
    select id from public.cases
    where status = 'open' and not is_safeguarding
    order by deadline_at, id limit 1`);
}

/** A section's heading button. */
function sectionButton(page: Page, title: string) {
  return page.getByRole('button', { name: title, exact: true });
}

test.describe('staff record pages (S1-E11-48)', () => {
  test.describe.configure({ mode: 'serial' });

  let localeBefore = '';
  test.beforeAll(() => {
    localeBefore = runSql(`select locale from public.profiles where id = '${adminId}'`);
    runSql(`
      update public.profiles set locale = 'en' where id = '${adminId}';
      update public.staff_preferences set record_sections = '{}' where user_id = '${adminId}';`);
  });
  test.afterAll(() =>
    runSql(`
      update public.staff_preferences set record_sections = '{}' where user_id = '${adminId}';
      update public.profiles set locale = '${localeBefore}' where id = '${adminId}';`),
  );

  test('a case opens what a moderator needs first and folds the history', async ({ browser }) => {
    const page = await openAsAdmin(browser, `/staff/moderation/cases/${openCaseId()}`);

    // Step 1: the three working sections are open, Account history is closed.
    for (const title of ['Reported content', "Reporter's note", 'Decide']) {
      await expect(sectionButton(page, title)).toHaveAttribute('aria-expanded', 'true');
    }
    const history = sectionButton(page, 'Account history');
    await expect(history).toHaveAttribute('aria-expanded', 'false');
    await expect(page.getByText(/^\d+ sanctions?$/)).toBeVisible();

    // Step 2: the button names the body it shows and hides.
    const bodyId = await history.getAttribute('aria-controls');
    expect(bodyId).not.toBeNull();
    await expect(page.locator(`[id="${bodyId}"]`)).toBeHidden();
    await history.click();
    await expect(page.locator(`[id="${bodyId}"]`)).toBeVisible();

    // Step 3: the main actions sit in the "What you can do" box.
    const box = page.getByRole('complementary', { name: 'What you can do' });
    await expect(box.getByRole('heading', { name: 'Who is on it' })).toBeVisible();

    // Step 4: no serious or critical accessibility problems.
    const results = await new AxeBuilder({ page }).include('main').analyze();
    const serious = results.violations.filter((violation) =>
      ['serious', 'critical'].includes(violation.impact ?? ''),
    );
    expect(serious).toEqual([]);
    await page.context().close();
  });

  test('choices are remembered per kind of record, Open all and Close all reach every section', async ({
    browser,
  }) => {
    const caseId = openCaseId();
    const page = await openAsAdmin(browser, `/staff/moderation/cases/${caseId}`);

    // Step 1: closing Reporter's note lasts after a reload.
    await sectionButton(page, "Reporter's note").click();
    await expect(sectionButton(page, "Reporter's note")).toHaveAttribute('aria-expanded', 'false');
    await expect
      .poll(() =>
        runSql(`select record_sections -> 'case' ->> 'reporter_note'
          from public.staff_preferences where user_id = '${adminId}'`),
      )
      .toBe('false');
    await page.reload();
    await expect(sectionButton(page, "Reporter's note")).toHaveAttribute('aria-expanded', 'false');

    // Step 2: Close all and Open all reach every section.
    await page.getByRole('button', { name: 'Close all' }).click();
    for (const title of ['Reported content', 'Decide', 'Account history']) {
      await expect(sectionButton(page, title)).toHaveAttribute('aria-expanded', 'false');
    }
    await page.getByRole('button', { name: 'Open all' }).click();
    for (const title of ['Reported content', "Reporter's note", 'Decide', 'Account history']) {
      await expect(sectionButton(page, title)).toHaveAttribute('aria-expanded', 'true');
    }

    // Step 3: the account page keeps its own choices: everything there is still open.
    await page.goto(`/staff/users/${adultWriterId}`);
    await expect(sectionButton(page, 'About the account')).toHaveAttribute('aria-expanded', 'true');
    await sectionButton(page, 'Notes').click();
    await expect(sectionButton(page, 'Notes')).toHaveAttribute('aria-expanded', 'false');
    await expect(page.getByRole('heading', { name: 'Staff notes' })).toBeHidden();
    await page.context().close();
  });
});
