/**
 * The Report queue's keyboard keys in a real browser (story S1-E11-46; staff redesign STAFF-5).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - J moves the focus to the first case and on to the next; K goes back;
 * - no key fires while typing in the queue's search field (WCAG 2.1.4);
 * - N jumps to the unclaimed case with the earliest deadline;
 * - C claims the case in focus, shows "Claimed." with Undo, and Undo lets go of it again;
 * - ? opens the list of keys, which passes axe; its switch turns the keys off, so J then does
 *   nothing, and the choice stays after a reload; the switch turns them back on.
 * Test data: the seed personas and the seeded cases; every claim made here is let go afterwards
 * and the moderator's keys setting is put back on.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** Opens the Report queue in English as the moderator, at desktop width (staff screens). */
async function openQueue(browser: Browser): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('moderator')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = 'moderator';`);
  const page = await context.newPage();
  await page.goto('/staff/moderation');
  await expect(caseLinks(page).first()).toBeVisible();
  return page;
}

/** The case reference links in the queue, in list order. */
function caseLinks(page: Page) {
  return page.locator('#queue-cases [data-queue-row]');
}

/** The case ID the next unclaimed case should be: open, nobody on it, earliest deadline. */
function earliestUnclaimedReference(): string {
  return runSql(`
    select c.reference from public.cases c
    where c.status = 'open' and c.claimed_by_user_id is null
    order by c.deadline_at, c.id limit 1`);
}

test.describe('the Report queue keys (S1-E11-46)', () => {
  test.describe.configure({ mode: 'serial' });

  test.afterAll(() =>
    runSql(`
      update public.cases set claimed_by_user_id = null, claimed_at = null
        where claimed_by_user_id = '00000000-0000-4000-8000-000000000010';
      update public.staff_preferences set queue_keys_on = true
        where user_id = '00000000-0000-4000-8000-000000000010';
      update public.profiles set locale = 'ro' where handle = 'moderator';`),
  );

  test('J and K move through the cases, N finds the next unclaimed one', async ({ browser }) => {
    const page = await openQueue(browser);

    // J starts on the first case and moves on; K comes back.
    await page.keyboard.press('j');
    await expect(caseLinks(page).nth(0)).toBeFocused();
    await page.keyboard.press('j');
    await expect(caseLinks(page).nth(1)).toBeFocused();
    await page.keyboard.press('k');
    await expect(caseLinks(page).nth(0)).toBeFocused();

    // Typing in a field: the letter goes into the field, the focus stays there.
    const search = page.locator('#queue-search');
    await search.click();
    await page.keyboard.press('j');
    await expect(search).toBeFocused();
    await expect(search).toHaveValue('j');
    await search.fill('');

    // N: the unclaimed case with the earliest deadline.
    await page.locator('body').click({ position: { x: 5, y: 5 } });
    await page.keyboard.press('n');
    await expect(page.locator(':focus')).toHaveText(earliestUnclaimedReference());
  });

  test('C claims the case in focus, and Undo lets go of it', async ({ browser }) => {
    const page = await openQueue(browser);
    await page.keyboard.press('n');
    const reference = (await page.locator(':focus').textContent()) ?? '';
    await page.keyboard.press('c');

    // Claimed, with Undo.
    await expect(page.getByText('Claimed.')).toBeVisible();
    await expect(
      caseLinks(page)
        .filter({ hasText: reference })
        .locator('xpath=ancestor::li')
        .getByText('Claimed by you'),
    ).toBeVisible();
    await page.getByRole('button', { name: 'Undo' }).click();
    await expect(
      caseLinks(page)
        .filter({ hasText: reference })
        .locator('xpath=ancestor::li')
        .getByText('Claimed by you'),
    ).toHaveCount(0);
  });

  test('? lists the keys, and its switch turns them off and on', async ({ browser }) => {
    const page = await openQueue(browser);
    await page.keyboard.press('?');
    const dialog = page.getByRole('dialog', { name: 'Keyboard keys' });
    await expect(dialog).toBeVisible();
    await expect(dialog.getByText('Claim the case')).toBeVisible();

    // The dialog passes axe.
    const axe = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    const serious = axe.violations.filter((issue) =>
      ['serious', 'critical'].includes(issue.impact ?? ''),
    );
    expect(serious).toEqual([]);

    // Off: J does nothing, and the choice stays after a reload.
    await dialog.getByRole('switch', { name: 'Use these keys' }).click();
    await expect(dialog.getByRole('switch', { name: 'Use these keys' })).toHaveAttribute(
      'aria-checked',
      'false',
    );
    await dialog.getByRole('button', { name: 'Close' }).click();
    await page.reload();
    await expect(caseLinks(page).first()).toBeVisible();
    await page.keyboard.press('j');
    await expect(caseLinks(page).first()).not.toBeFocused();

    // The button finds the dialog without a key, and the switch turns the keys back on.
    await page.getByRole('button', { name: 'Keyboard keys' }).click();
    await dialog.getByRole('switch', { name: 'Use these keys' }).click();
    await expect(dialog.getByRole('switch', { name: 'Use these keys' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    await page.keyboard.press('Escape');
    await expect(dialog).toBeHidden();
    await page.keyboard.press('j');
    await expect(caseLinks(page).first()).toBeFocused();
  });
});
