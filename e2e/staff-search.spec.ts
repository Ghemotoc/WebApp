/**
 * Find anything in a real browser (story S1-E11-43, STAFF-1; staff redesign approved by Robert,
 * 27 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - "Find anything" and Ctrl K open the dialog with the focus in the field; Escape closes it and
 *   the focus goes back (criterion 1);
 * - results come in groups: a page by its name, an account by its username (criterion 2);
 * - an exact case reference and Enter open that case, which then shows under Recent when the
 *   field is empty (criterion 3; S1-E11-42, criterion 3);
 * - support, who can't open cases, finds no case (criterion 2: only areas the role can open);
 * - the open dialog passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Criteria 4 to 6 (email search masked and logged, a member refused, per-role groups) are proved
 * by supabase/tests/database/455-staff-search.test.sql.
 * Test data: seed personas and the oldest seed report case still in the database (R-000001 after a
 * reset; another spec's clean-up may have removed it); the owner's recent list is emptied first.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/**
 * The reference of the oldest report case still in the database.
 *
 * Why not "R-000001" by name: epic-s1-e10.spec.ts clears adult_writer's open cases before its
 * journey, and the seed case R-000001 can be one of them, so when that spec runs first on the
 * same database the fixed reference finds nothing (Mac run BE, 11 Dec 2026).
 */
function oldestCaseReference(): string {
  return runSql(
    "select reference from public.cases where reference like 'R-%' order by reference limit 1;",
  );
}

/** Opens an address in English as a persona, on a wide screen. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Presses Ctrl K once the staff frame has loaded (the key listener comes with it).
 *
 * @param page - a staff page
 */
async function pressFindKeys(page: Page) {
  // The button carries the shortcut, so this works in both languages.
  await expect(page.locator('header button[aria-keyshortcuts]')).toBeVisible();
  await page.keyboard.press('Control+k');
}

/** The Find anything dialog. */
function searchDialog(page: Page) {
  return page.getByRole('dialog', { name: 'Find anything' });
}

test.describe('Find anything (S1-E11-43)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    runSql(`delete from public.staff_preferences where user_id in
      (select id from public.profiles where handle in ('owner', 'support'));`);
  });
  test.afterAll(() => {
    runSql(`delete from public.staff_preferences where user_id in
      (select id from public.profiles where handle in ('owner', 'support'));`);
    runSql(`update public.profiles set locale = 'ro' where handle in ('owner', 'support');`);
  });

  test('the button and Ctrl K open it, Escape closes it and gives the focus back', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    // Step 1: the top bar's button opens it with the focus in the field.
    const button = page.getByRole('button', { name: /^Find a page, account, case or story/ });
    await button.click();
    await expect(searchDialog(page)).toBeVisible();
    await expect(page.getByRole('searchbox', { name: 'Search staff records' })).toBeFocused();
    // Step 2: Escape closes it and the focus is back on the button.
    await page.keyboard.press('Escape');
    await expect(searchDialog(page)).toBeHidden();
    await expect(button).toBeFocused();
    // Step 3: Ctrl K opens it from the page.
    await pressFindKeys(page);
    await expect(searchDialog(page)).toBeVisible();
    await page.context().close();
  });

  test('Ctrl K straight after Escape opens it again, every time', async ({ browser }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    await pressFindKeys(page);
    await expect(searchDialog(page)).toBeVisible();
    // The browser tells the page about Escape a moment late; ten fast tries would show it.
    for (let attempt = 0; attempt < 10; attempt += 1) {
      await Promise.all([page.keyboard.press('Escape'), page.keyboard.press('Control+k')]);
      await expect(searchDialog(page)).toBeVisible();
    }
    await page.context().close();
  });

  test('results come in groups, and an exact code opens with Enter', async ({ browser }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    await pressFindKeys(page);
    const dialog = searchDialog(page);
    const field = dialog.getByRole('searchbox', { name: 'Search staff records' });
    // Step 1: a page by its name, an account by its username.
    await field.fill('audit');
    await expect(
      dialog.getByRole('region', { name: 'Pages' }).getByRole('link', { name: 'Audit log' }),
    ).toBeVisible();
    await field.fill('adult_wr');
    await expect(
      dialog.getByRole('region', { name: 'Accounts' }).getByRole('link', { name: /@adult_writer/ }),
    ).toBeVisible();
    // Step 2: the exact case reference and Enter open the case.
    const caseReference = oldestCaseReference();
    await field.fill(caseReference);
    await expect(dialog.getByRole('region', { name: 'Cases' })).toBeVisible();
    // The case page keeps itself under Recent in the background (remember_staff_record()), so
    // the test waits for that answer before opening the dialog again; reopening sooner raced it.
    const remembered = page.waitForResponse((response) =>
      response.url().includes('/rpc/remember_staff_record'),
    );
    await field.press('Enter');
    await expect(page).toHaveURL(/\/staff\/moderation\/cases\/[0-9a-f-]{36}$/);
    await expect(dialog).toBeHidden();
    await remembered;
    // Step 3: the empty field now lists the case under Recent.
    await pressFindKeys(page);
    await expect(
      dialog
        .getByRole('region', { name: 'Recent' })
        .getByRole('link', { name: new RegExp(caseReference) }),
    ).toBeVisible();
    await page.context().close();
  });

  test('support finds no case: only the areas the role can open', async ({ browser }) => {
    const page = await openAs(browser, 'support', '/staff/support');
    await pressFindKeys(page);
    const dialog = searchDialog(page);
    const caseReference = oldestCaseReference();
    await dialog.getByRole('searchbox', { name: 'Search staff records' }).fill(caseReference);
    await expect(dialog.getByRole('status')).toHaveText(`Nothing found for “${caseReference}”.`);
    await page.context().close();
  });

  for (const view of everyView(['/staff/audit-log'])) {
    test(`axe, open dialog: ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      const { session } = await signInPersona('owner');
      await useSessionInBrowser(page.context(), session);
      await checkScreen(page, view, async (opened) => {
        await pressFindKeys(opened);
        await opened.getByRole('searchbox').fill('adult');
      });
    });
  }
});
