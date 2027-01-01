/**
 * The admin shell in a real browser (story S1-E11-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - a member at /staff sees "This part is for staff" and no staff menu, and a visitor is sent to
 *   the staff sign-in page with "Continue with Google" (S1-E2-07c; board S13); the database gives neither
 *   anything (the pgTAP test 040 proves the server side);
 * - each staff persona sees only the areas its role allows (architecture 1.8.3): owner and admin
 *   get Moderation (S1-E10-03a), Users (S1-E11-02, with Invites as its tab), Roles and Audit
 *   log (and Website, CMS-1b), the moderator gets Moderation and Users, support gets Users, the content editor gets
 *   Guides (GUIDES-4);
 * - the owner searches the audit log, exports a CSV file, and the export is itself logged;
 * - the staff look matches the member site by day: a white page and the 4 px plum Staff strip on
 *   the top bar with the Staff tag (S1-E11-40);
 * - every staff screen passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: seed personas only.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** Opens an address in English as a persona. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
): Promise<Page> {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * The staff menu's link names, in order, closed groups included (S1-E11-41: a closed group keeps
 * its links in the page, hidden, so the list still says which areas the role has).
 */
async function menuLinks(page: Page): Promise<string[]> {
  const navigation = page.getByRole('navigation', { name: 'Staff' }).first();
  await expect(navigation).toBeVisible();
  const texts = await navigation.getByRole('link', { includeHidden: true }).allTextContents();
  return texts.map((text) => text.trim());
}

test.describe('admin shell (S1-E11-01)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(() => {
    runSql(`update public.profiles set locale = 'ro'
      where handle in ('owner', 'admin', 'moderator', 'support', 'editor', 'adult_writer');`);
  });

  test('a member is refused and a visitor is sent to the staff sign-in page', async ({
    browser,
    page,
  }) => {
    const memberPage = await openAs(browser, 'adult_writer', '/staff/audit-log');
    await expect(memberPage.getByRole('heading', { name: 'This part is for staff' })).toBeVisible();
    await expect(memberPage.getByRole('navigation', { name: 'Staff' })).toHaveCount(0);
    await expect(memberPage.getByRole('heading', { name: 'Audit log' })).toHaveCount(0);

    // A visitor at any staff address lands on the staff sign-in page (board S13, NEWLOOK-14).
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/staff');
    await expect(page).toHaveURL(/\/staff\/sign-in$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Sign in' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Continue with Google' })).toBeVisible();
  });

  test('each staff persona sees only the areas its role allows', async ({ browser }) => {
    // Today, the staff front page, heads every menu (board S09, NEWLOOK-14).
    // Featured (LOOK-4a), Logs (LOGS-1) and Waitlist (WAITLIST-1) are for the owner and admins only.
    // Writers’ hub (GAPS-12c) is for staff with the contests area: the owner and admins.
    // Page builder (S1-E11-34, CMS-2b) is for the owner, admins and moderators.
    const ownerPage = await openAs(browser, 'owner', '/staff');
    expect(await menuLinks(ownerPage)).toEqual([
      'Today',
      'Moderation',
      'Pictures to check',
      'Moderator mail',
      'Appeals',
      'Safety contacts',
      'On call',
      'Users',
      'Waitlist',
      'Support tickets',
      'Data requests',
      'Schools',
      'Roles',
      'Stories',
      'Classics',
      'Tags',
      'Featured',
      'Contests',
      'Writers’ hub',
      'Forums',
      'Website',
      'Guides',
      'Page builder',
      'Sponsors',
      'Settings',
      'Metrics',
      'Logs',
      'Audit log',
    ]);
    // In the top bar: the list of opened pictures on this page can name the same person.
    await expect(ownerPage.getByRole('banner').getByText('@owner')).toBeVisible();
    await expect(ownerPage.getByText('Owner', { exact: true })).toBeVisible();

    const adminPage = await openAs(browser, 'admin', '/staff');
    expect(await menuLinks(adminPage)).toEqual([
      'Today',
      'Moderation',
      'Pictures to check',
      'Moderator mail',
      'Appeals',
      'Safety contacts',
      'On call',
      'Users',
      'Waitlist',
      'Support tickets',
      'Data requests',
      'Schools',
      'Roles',
      'Stories',
      'Classics',
      'Tags',
      'Featured',
      'Contests',
      'Writers’ hub',
      'Forums',
      'Website',
      'Guides',
      'Page builder',
      'Sponsors',
      'Settings',
      'Metrics',
      'Logs',
      'Audit log',
    ]);

    // A moderator gets the queue (S1-E10-03a) with Pictures to check (ADMIN-2e1b), moderator mail (S1-E10-11), appeals (S1-E10-07),
    // reads the safety contacts (S1-E10-13b), has Users (S1-E11-02) and, with the seed's teacher
    // checks permission, Schools (S1-E2-11), and builds landing pages in the Page builder (S1-E11-34).
    const moderatorPage = await openAs(browser, 'moderator', '/staff');
    expect(await menuLinks(moderatorPage)).toEqual([
      'Today',
      'Moderation',
      'Pictures to check',
      'Moderator mail',
      'Appeals',
      'Safety contacts',
      'On call',
      'Users',
      'Schools',
      'Stories',
      'Tags',
      'Page builder',
      'Metrics',
    ]);

    // Support has Users (S1-E11-02), keeps the safety contacts (S1-E10-13b) and sees the on-call
    // rota (S1-E10-09). Owner, admin, moderator and support all see Stories (S1-E11-07); owner, admin
    // and support handle Data requests (S1-E11-09).
    const supportPage = await openAs(browser, 'support', '/staff');
    expect(await menuLinks(supportPage)).toEqual([
      'Today',
      'Safety contacts',
      'On call',
      'Users',
      'Support tickets',
      'Data requests',
      'Stories',
    ]);

    // The content editor's one area is writing guides (GUIDES-4; Robert, 28 Nov 2026).
    const editorPage = await openAs(browser, 'editor', '/staff/audit-log');
    expect(await menuLinks(editorPage)).toEqual(['Today', 'Guides']);
    await expect(
      editorPage.getByText('Only an owner or admin can see the audit log.'),
    ).toBeVisible();
  });

  test('the owner searches the audit log and exports it, and the export is logged', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    await expect(page.getByRole('heading', { name: 'Audit log' })).toBeVisible();

    // A sensitive read written by the moderator, so there is a known row to find.
    runSql(`select set_config('request.jwt.claims',
        '{"sub": "00000000-0000-4000-8000-000000000010", "role": "authenticated"}', true),
      public.log_sensitive_read('email_revealed', 'profiles',
        '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001');`);

    const form = page.getByRole('form', { name: 'Search the audit log' });
    await form.getByLabel('Action starts with').fill('sensitive_read.');
    await form.getByLabel('Staff member').fill('@Moderator');
    await form.getByRole('button', { name: 'Search' }).click();
    const firstRow = page.getByRole('row').nth(1);
    await expect(firstRow).toContainText('@moderator');
    await expect(firstRow).toContainText('sensitive_read.email_revealed');
    await expect(firstRow).toContainText('@adult_writer (00000000)');
    // Never the full user ID on the list (architecture 1.6).
    await expect(firstRow).not.toContainText('00000000-0000-4000-8000-000000000001');

    const exportsBefore = Number(
      runSql(`select count(*) from public.audit_log where action = 'audit_log.exported'`),
    );
    const downloadPromise = page.waitForEvent('download');
    await page.getByRole('button', { name: 'Export CSV' }).click();
    const download = await downloadPromise;
    expect(download.suggestedFilename()).toMatch(/^audit-log-\d{4}-\d{2}-\d{2}\.csv$/);
    const csv = await (await download.createReadStream()).toArray();
    const text = Buffer.concat(csv).toString('utf8');
    expect(text.startsWith('﻿time,staff,actor,actor_user_id_short,action')).toBe(true);
    expect(text).toContain('sensitive_read.email_revealed');
    await expect(page.getByText(/Exported \d+ rows/)).toBeVisible();
    expect(
      Number(runSql(`select count(*) from public.audit_log where action = 'audit_log.exported'`)),
    ).toBe(exportsBefore + 1);
  });

  test('the staff look matches the member site, with the Revolver Staff strip (S1-E11-40, board S01)', async ({
    browser,
  }) => {
    const ownerPage = await openAs(browser, 'owner', '/staff');
    await expect(ownerPage.getByRole('heading', { level: 1 })).toBeVisible();
    // Step 1: the page is white by day, as on member pages (staff canvas v12).
    const frame = ownerPage.locator('[data-area="staff"]');
    await expect(frame).toHaveCSS('background-color', 'rgb(255, 255, 255)');
    // Step 2: a 4 px Revolver strip (#2A0E33, board S01) runs along the top of the top bar, with the
    // Staff tag beside the logo.
    const bar = ownerPage.locator('[data-area="staff"] header').first();
    await expect(bar).toHaveCSS('border-top-width', '4px');
    await expect(bar).toHaveCSS('border-top-color', 'rgb(42, 14, 51)');
    await expect(bar.getByText('Staff', { exact: true })).toBeVisible();
    await ownerPage.context().close();
  });

  for (const view of everyView(['/staff', '/staff/audit-log'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The account's language wins over the browser's (S1-E1-04), and earlier tests here set it
      // to English, so it is set to the view's language first (no race between the two).
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      await useSessionInBrowser(page.context(), (await signInPersona('owner')).session);
      await checkScreen(page, view);
    });
  }

  for (const view of everyView(['/staff'])) {
    test(`axe, refused: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The account's language wins over the browser's (S1-E1-04), and earlier tests here set it
      // to English, so it is set to the view's language first (no race between the two).
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = 'adult_writer';`,
      );
      await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
      await checkScreen(page, view);
    });
  }
});
