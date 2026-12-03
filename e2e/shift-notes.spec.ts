/**
 * Shift notes on Today in a real browser (story S1-E11-50, STAFF-7; staff redesign approved by
 * Robert, 27 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - the Shift note box says never to name a safeguarding reporter, and an empty note is refused
 *   beside the field with the focus on it (criteria 1 and 4);
 * - a moderator on the rota leaves a note; the next person (support) sees it at the top of Today
 *   with who wrote it, and "Read" folds it, still folded after a reload (criterion 2);
 * - the writer can change the note in its first hour, support can't (criterion 3);
 * - the content editor, not on the on-call rota, sees no shift notes;
 * - Today with a note passes axe at 390, 768 and 1440 px, by day and at night.
 * The table's rules (who reads and writes, the hour, no deletes, 90 days) are proved by
 * supabase/tests/database/462-staff-shift-notes.test.sql.
 * Test data: seed personas; every note this file writes is deleted afterwards.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The note the moderator leaves. */
const NOTE = 'Waiting on the police for case R-000007. Check the reply after 10:00.';

/** Opens Today in English as a persona, on a wide screen. */
async function openTodayAs(browser: Browser, persona: SignInPersonaName): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const page = await context.newPage();
  await page.goto('/staff');
  await expect(page.getByRole('heading', { level: 1, name: 'Today' })).toBeVisible();
  return page;
}

/** Removes every shift note, as the table's owner (staff can't delete one). */
function removeNotes() {
  runSql('delete from public.staff_shift_notes;');
}

test.describe('Shift notes (S1-E11-50)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(removeNotes);
  test.afterAll(() => {
    removeNotes();
    runSql(`update public.profiles set locale = 'ro'
      where handle in ('moderator', 'support', 'editor');`);
  });

  test('a moderator leaves a note; an empty one is refused beside the field', async ({
    browser,
  }) => {
    const page = await openTodayAs(browser, 'moderator');
    const form = page.getByRole('form', { name: 'Shift note' });
    const field = form.getByRole('textbox', { name: 'Note for the next person on call' });
    // Step 1: the hint about safeguarding reporters is under the field.
    await expect(form.getByText('Never name the reporter of a safeguarding case.')).toBeVisible();
    // Step 2: an empty note is refused in words, with the focus on the field.
    await form.getByRole('button', { name: 'Leave the note' }).click();
    await expect(form.getByText('Write the note first.')).toBeVisible();
    await expect(field).toBeFocused();
    // Step 3: the note is left and shows at the top, with Edit for its writer.
    await field.fill(NOTE);
    await form.getByRole('button', { name: 'Leave the note' }).click();
    const latest = page.getByRole('region', { name: 'Latest shift note' });
    await expect(latest.getByText(NOTE)).toBeVisible();
    await expect(latest.getByText(/From @moderator/)).toBeVisible();
    await expect(latest.getByRole('button', { name: 'Edit' })).toBeVisible();
    await page.context().close();
  });

  test('the next person sees the note, and Read folds it after a reload too', async ({
    browser,
  }) => {
    const page = await openTodayAs(browser, 'support');
    const latest = page.getByRole('region', { name: 'Latest shift note' });
    await expect(latest.getByText(NOTE)).toBeVisible();
    // Only the writer may change it.
    await expect(latest.getByRole('button', { name: 'Edit' })).toHaveCount(0);
    await latest.getByRole('button', { name: 'Read' }).click();
    await expect(latest.getByText(NOTE)).toBeHidden();
    await page.reload();
    await expect(latest.getByRole('button', { name: 'Show' })).toBeVisible();
    await expect(latest.getByText(NOTE)).toBeHidden();
    await page.context().close();
  });

  test('the content editor, not on the rota, sees no shift notes', async ({ browser }) => {
    const page = await openTodayAs(browser, 'editor');
    await expect(page.getByRole('heading', { name: 'Shift note' })).toHaveCount(0);
    await page.context().close();
  });

  for (const view of everyView(['/staff'])) {
    test(`axe, Today with a shift note: ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'support';`);
      await useSessionInBrowser(page.context(), (await signInPersona('support')).session);
      await checkScreen(page, view);
    });
  }
});
