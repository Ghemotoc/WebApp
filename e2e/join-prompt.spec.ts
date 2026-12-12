/**
 * The join prompt for visitors in a real browser (board A19 of the website new look; Robert,
 * 10 Dec 2026, 10:14 UTC, copy pass canvas Version 40).
 *
 * What it proves:
 * - a visitor who opens a second reading page sees "Keep every story you start", with Join free
 *   and Log in leading to the Join and Log in pages and back to the page they were on;
 * - "Not now" closes it and keeps it closed on the next pages (3 days, on this device);
 * - Escape closes it for this visit only, without counting as "Not now";
 * - a line staff save in Staff › Website › Join prompt shows in the dialog;
 * - the open dialog has no serious axe issue at phone and desktop width, by day and at night.
 * The rules themselves (which pages, 60 seconds or the second page, the chapter's end, three
 * "Not now" at most) are in src/features/join-prompt/lib/joinPromptRules.test.ts, and the covers
 * and promotion lines in supabase/tests/database/491-join-prompt.test.sql.
 * Test data: the seed keeps the join_prompt switch off for the older tests; this spec switches it
 * on and puts it back, and removes the line it saves.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The line this spec saves, removed again afterwards. */
const staffLine = 'Join this week: a test line.';

/** Switches the prompt on or off and removes this spec's line. */
function resetJoinPrompt(isOn: boolean) {
  runSql(`update public.feature_flags set is_enabled = ${isOn} where key = 'join_prompt';
    delete from public.join_prompt_promotions where words = '${staffLine}';`);
}

/** Opens a visitor's page in English, in a fresh browser context (a new visit). */
async function openAsVisitor(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** The dialog, by its heading. */
function joinPrompt(page: Page) {
  return page.getByRole('dialog', { name: 'Keep every story you start' });
}

/**
 * Opens /classics as the visit's second reading page. The prompt's code loads after the page
 * itself, so this first waits until it has counted the page on screen; going on before that
 * would leave /classics the first page counted, and the prompt would wait its 60 seconds.
 *
 * @param page - a visitor's page on a first reading page
 */
async function openSecondReadingPage(page: Page) {
  await expect
    .poll(() =>
      page.evaluate(() => {
        const visit = JSON.parse(sessionStorage.getItem('joinPrompt.visit') ?? '{}') as {
          pagesSeen?: number;
        };
        return visit.pagesSeen ?? 0;
      }),
    )
    .toBeGreaterThanOrEqual(1);
  await page.goto('/classics');
}

test.describe('the join prompt for visitors (board A19)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => resetJoinPrompt(true));
  test.afterAll(() => {
    resetJoinPrompt(false);
    runSql(`update public.profiles set locale = 'ro' where handle = 'admin';`);
  });

  test('opens on the second reading page and leads to Join and Log in', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/discover');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(joinPrompt(page)).toBeHidden();
    await openSecondReadingPage(page);
    const dialog = joinPrompt(page);
    await expect(dialog).toBeVisible({ timeout: 15_000 });
    // Join free is the one main action and holds the focus as it opens.
    const join = dialog.getByRole('link', { name: 'Join free' });
    await expect(join).toBeFocused();
    await expect(join).toHaveAttribute('href', '/sign-up?next=%2Fclassics');
    await expect(dialog.getByRole('link', { name: 'Log in' })).toHaveAttribute(
      'href',
      '/sign-in?next=%2Fclassics',
    );
    // Board A19: no close cross.
    await expect(dialog.getByRole('button', { name: /close/i })).toHaveCount(0);
    await join.click();
    await expect(page).toHaveURL(/\/sign-up\?next=%2Fclassics$/);
    await expect(joinPrompt(page)).toBeHidden();
    await page.context().close();
  });

  test('Not now keeps it closed on the next pages', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/discover');
    await openSecondReadingPage(page);
    await joinPrompt(page).getByRole('button', { name: 'Not now' }).click();
    await expect(joinPrompt(page)).toBeHidden();
    const notNow = await page.evaluate(() => localStorage.getItem('joinPrompt.notNow'));
    expect(JSON.parse(notNow ?? '{}')).toMatchObject({ count: 1 });
    // A new visit on this device stays quiet for 3 days.
    await page.evaluate(() => sessionStorage.clear());
    await page.goto('/discover');
    await openSecondReadingPage(page);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(joinPrompt(page)).toBeHidden();
    await page.context().close();
  });

  test('Escape closes it for this visit only', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/discover');
    await openSecondReadingPage(page);
    await expect(joinPrompt(page)).toBeVisible({ timeout: 15_000 });
    await page.keyboard.press('Escape');
    await expect(joinPrompt(page)).toBeHidden();
    // Escape isn't "Not now": nothing kept on the device, only this visit's "shown".
    expect(await page.evaluate(() => localStorage.getItem('joinPrompt.notNow'))).toBeNull();
    const visit = await page.evaluate(() => sessionStorage.getItem('joinPrompt.visit'));
    expect(JSON.parse(visit ?? '{}')).toMatchObject({ hasShown: true });
    await page.context().close();
  });

  test('a line staff save shows in the dialog', async ({ browser }) => {
    // Step 1: an admin saves an English line in Staff › Website › Join prompt.
    runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
    const staffContext = await browser.newContext();
    await useSessionInBrowser(staffContext, (await signInPersona('admin')).session);
    await staffContext.addInitScript(([key, value]) => localStorage.setItem(key, value), [
      LANGUAGE_STORAGE_KEY,
      'en',
    ] as const);
    const staffPage = await staffContext.newPage();
    await staffPage.goto('/staff/website/join-prompt');
    await expect(
      staffPage.getByRole('heading', { name: 'Join prompt for visitors' }),
    ).toBeVisible();
    await staffPage.getByRole('textbox', { name: 'Line' }).fill(staffLine);
    await staffPage.getByRole('button', { name: 'Save line' }).click();
    await expect(staffPage.getByText('Line saved.')).toBeVisible();
    await expect(
      staffPage.getByRole('list', { name: 'Promotion lines' }).getByText(staffLine),
    ).toBeVisible();
    await staffContext.close();
    // Step 2: the newest live English line is the one a visitor reads.
    const page = await openAsVisitor(browser, '/discover');
    await openSecondReadingPage(page);
    await expect(joinPrompt(page).getByText(staffLine)).toBeVisible({ timeout: 15_000 });
    await page.context().close();
  });

  for (const width of [390, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`the open dialog has no serious axe issue at ${width} px, ${theme}`, async ({
        page,
      }) => {
        // The visit already counts one page, so the page opened next opens the dialog.
        await page.addInitScript(() => {
          if (sessionStorage.getItem('joinPrompt.visit') !== null) return;
          const visit = { startedAt: Date.now(), pagesSeen: 1, hasShown: false };
          sessionStorage.setItem('joinPrompt.visit', JSON.stringify(visit));
        });
        await checkScreen(
          page,
          { address: '/discover', width, theme, language: 'en' },
          async () => {
            await expect(joinPrompt(page)).toBeVisible({ timeout: 15_000 });
          },
        );
      });
    }
  }
});
