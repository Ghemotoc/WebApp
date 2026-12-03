/**
 * Today in a real browser (story S1-E11-44, STAFF-2; staff redesign approved by Robert,
 * 27 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - /staff is titled "Today" and shows the open removal order above the list, with its time
 *   words and "Open the order" (criteria 1 and 2);
 * - a moderator's Needs you list offers Claim on a case nobody holds; Claim takes it and opens
 *   the case (criterion 1);
 * - support sees the waiting ticket and no case; the content editor reads "Nothing waits for you."
 *   (criteria 1 and 3);
 * - the Numbers box starts closed, and stays open after a reload once opened (criterion 4);
 * - Today passes axe and doesn't scroll sideways at 390, 768 and 1440 px, by day and at night.
 * Criterion 6 (each role's rows, at most 50) is proved by
 * supabase/tests/database/456-staff-today.test.sql.
 * Test data: seed personas, the seed removal order TCO-0001 and case R-000007; one ticket this
 * file adds and removes.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The ticket number this file adds, far from the seed's and other tests' numbers. */
const TICKET_NUMBER = 944401;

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

/** The Needs you list. */
function needsYou(page: Page) {
  return page.getByRole('region', { name: 'Needs you' });
}

/** Gives the seed case R-000007 back to nobody, as the seed has it. */
function releaseCase() {
  runSql(`update public.cases set claimed_by_user_id = null, claimed_at = null
    where reference = 'R-000007';`);
}

test.describe('Today (S1-E11-44)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    releaseCase();
    runSql(`insert into public.support_tickets (number, requester_email, subject, channel)
      values (${TICKET_NUMBER}, 'reader@example.com', 'Today test ticket', 'email')
      on conflict do nothing;`);
  });
  test.afterAll(() => {
    releaseCase();
    runSql(`delete from public.support_tickets where number = ${TICKET_NUMBER};`);
    runSql(`update public.profiles set locale = 'ro'
      where handle in ('moderator', 'support', 'editor');`);
  });

  test('the removal order sits above the list, and Claim takes a case and opens it', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'moderator', '/staff');
    await expect(page.getByRole('heading', { level: 1, name: 'Today' })).toBeVisible();

    // Step 1: the open removal order, with its time words and a link to it (criterion 2).
    const order = page.getByRole('region', { name: 'Removal order TCO-0001' });
    await expect(order.getByText(/The hour has passed|Remove it/)).toBeVisible();
    await expect(order.getByRole('link', { name: 'Open the order' })).toHaveAttribute(
      'href',
      /\/staff\/moderation\/cases\//,
    );
    await expect(needsYou(page).getByText('TCO-0001')).toHaveCount(0);

    // Step 2: Claim takes a case nobody holds and opens it (criterion 1).
    await needsYou(page).getByRole('button', { name: 'Claim R-000007' }).click();
    await expect(page).toHaveURL(/\/staff\/moderation\/cases\/[0-9a-f-]{36}$/);
    expect(
      runSql(`select p.handle from public.cases c join public.profiles p on p.id = c.claimed_by_user_id
        where c.reference = 'R-000007';`),
    ).toBe('moderator');
    await page.context().close();
  });

  test('support sees the ticket and no case; the content editor has nothing waiting', async ({
    browser,
  }) => {
    const support = await openAs(browser, 'support', '/staff');
    await expect(
      needsYou(support).getByRole('link', { name: `Open #${TICKET_NUMBER}` }),
    ).toHaveAttribute('href', `/staff/support/${TICKET_NUMBER}`);
    await expect(needsYou(support).getByText('Report', { exact: true })).toHaveCount(0);
    await support.context().close();

    const editor = await openAs(browser, 'editor', '/staff');
    await expect(needsYou(editor).getByText('Nothing waits for you.')).toBeVisible();
    await editor.context().close();
  });

  test('the Numbers box starts closed and remembers being opened', async ({ browser }) => {
    const page = await openAs(browser, 'moderator', '/staff');
    const numbers = page.locator('details', { hasText: 'Numbers' }).first();
    await expect(numbers).not.toHaveAttribute('open');
    await page.getByText('Numbers', { exact: true }).click();
    await expect(page.getByRole('link', { name: /Reports waiting/ })).toBeVisible();

    await page.reload();
    await expect(page.getByRole('link', { name: /Reports waiting/ })).toBeVisible();
    await page.context().close();
  });

  for (const view of everyView(['/staff'])) {
    test(`axe, Today with the Numbers box open: ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'support';`);
      await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
      await checkScreen(page, view, async (opened) => {
        await opened.locator('details summary').first().click();
      });
    });
  }
});
