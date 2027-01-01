/**
 * Staff › Guides in a real browser (stories GUIDES-4 and S1-E11-125; staff boards S10 and S11).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - a content editor writes a guide with a visual block, saves it and asks for a review; it moves from Drafts to
 *   Waiting for review, the editor can't approve it and sees no Publish button (criterion 1);
 * - an admin sees Approve on it, and publishing it with empty fields is refused with the list of
 *   fields to fix and the focus on the first one (criterion 2);
 * - Due for review lists a live guide whose review day has passed (criterion 3);
 * - the list and the editor pass axe and don't scroll sideways at 1440 px (staff screens are drawn
 *   at desktop width only).
 * Test data: an area, an author and a due guide published straight into cms_versions, and the
 * guide the editor writes, all with addresses starting "e2e-", deleted afterwards. Audit log rows
 * stay: nobody can delete them.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The seeded admin persona, credited with the versions this spec publishes. */
const adminId = '00000000-0000-4000-8000-000000000009';

/** Removes every guide version this spec made. */
function cleanUp(): void {
  runSql(`delete from public.cms_versions
    where content_kind in ('guide', 'guide_area', 'guide_author') and entry_key like 'e2e-%';`);
}

/** Publishes one live version of a guide kind in English, as of today. */
function publish(kind: string, key: string, content: Record<string, unknown>): void {
  const json = JSON.stringify(content).replaceAll("'", "''");
  runSql(`
    insert into public.cms_versions (content_kind, entry_key, market_code, language_code, content,
      status, show_from, user_id, published_at)
    values ('${kind}', '${key}', null, 'en', '${json}'::jsonb, 'published',
      public.romania_today(), '${adminId}', now());`);
}

/** Opens Staff › Guides as a persona, in English, at desktop width. */
async function openGuides(browser: Browser, persona: SignInPersonaName, path = '/staff/guides') {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  const page = await context.newPage();
  await page.goto(path);
  await expect(page.getByRole('heading', { level: 1, name: 'Writing guides' })).toBeVisible();
  return page;
}

/** Checks axe and the page width. */
async function expectAccessibleAndFitting(page: Page): Promise<void> {
  await waitForAnimationsToFinish(page);
  await page.emulateMedia({ reducedMotion: 'reduce' });
  const results = await new AxeBuilder({ page })
    .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
    .analyze();
  const serious = results.violations.filter(
    (violation) => violation.impact === 'serious' || violation.impact === 'critical',
  );
  expect(serious).toEqual([]);
  const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
  expect(pageWidth).toBeLessThanOrEqual(1440);
}

test.describe('Staff › Guides (GUIDES-4)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    publish('guide_area', 'e2e-area', {
      title: 'E2E area',
      summary: 'Guides for the test.',
      order: 9,
    });
    publish('guide_author', 'e2e-author', {
      name: 'E2E Author',
      role: 'Tester',
      bio: 'Writes tests.',
    });
  });
  test.afterAll(cleanUp);

  test('a content editor writes a guide and asks for a review, and can’t approve it', async ({
    browser,
  }) => {
    const page = await openGuides(browser, 'editor');
    await expectAccessibleAndFitting(page);
    // Step 1: a new guide with an address and a title, saved as a draft.
    await page.getByRole('button', { name: 'New guide' }).click();
    await page.getByLabel('Web address').fill('e2e-staff-guide');
    await page.getByLabel('Title', { exact: true }).fill('E2E staff guide');
    // The first step gets a ready block: a checklist, picked and filled in (S1-E11-125).
    const firstStep = page.getByRole('group', { name: 'Step 1', exact: true });
    await firstStep.getByLabel('Block', { exact: true }).selectOption('checklist');
    await firstStep.getByRole('button', { name: 'Add a block' }).click();
    await firstStep.getByLabel('Question 1', { exact: true }).fill('Who speaks?');
    await page.getByRole('button', { name: 'Save draft' }).click();
    await expect(page.getByText('Draft saved.')).toBeVisible();
    await expect(firstStep.getByLabel('Question 1', { exact: true })).toHaveValue('Who speaks?');
    await expectAccessibleAndFitting(page);
    // Step 2: no Publish for a content editor; asking for a review moves it to the waiting list.
    await expect(page.getByRole('button', { name: 'Publish' })).toHaveCount(0);
    await page.getByRole('button', { name: 'Ask for review' }).click();
    await expect(page.getByText('Sent for review.')).toBeVisible();
    await expect(page.getByText('Someone else on the team reviews this guide.')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Approve' })).toHaveCount(0);
    // Step 3: the lists.
    await page.getByRole('button', { name: 'Back to the list' }).click();
    await expect(page.getByText('E2E staff guide')).toHaveCount(0);
    await page.getByRole('link', { name: 'Waiting for review' }).click();
    await expect(page.getByRole('button', { name: 'Edit E2E staff guide' })).toBeVisible();
    await page.context().close();
  });

  test('an admin can approve it, and publishing empty fields lists them and focuses the first', async ({
    browser,
  }) => {
    const page = await openGuides(browser, 'admin', '/staff/guides/waiting');
    await page.getByRole('button', { name: 'Edit E2E staff guide' }).click();
    await expect(page.getByRole('button', { name: 'Approve' })).toBeVisible();
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText('Fix these fields before publishing')).toBeVisible();
    await expect(page.getByText(/Card line: Fill this in\./)).toBeVisible();
    // The second question of the checklist is still empty, and the list says where.
    await expect(page.getByText(/Step 1, Block 1, Question 2: Fill this in\./)).toBeVisible();
    await expect(page.locator('#guide-field-summary')).toBeFocused();
    await expectAccessibleAndFitting(page);
    await page.context().close();
  });

  test('Due for review lists a live guide whose review day has passed', async ({ browser }) => {
    publish('guide', 'e2e-due-guide', {
      title: 'E2E due guide',
      area: 'e2e-area',
      author: 'e2e-author',
      reviewBy: '2026-01-01',
    });
    const page = await openGuides(browser, 'editor', '/staff/guides/due');
    await expect(page.getByRole('button', { name: 'Edit E2E due guide' })).toBeVisible();
    await expect(page.getByText(/Review by/)).toBeVisible();
    await expectAccessibleAndFitting(page);
    await page.context().close();
  });
});
