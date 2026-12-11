/**
 * Tips for new members in a real browser (board A16 of the website new look; the doc "Content:
 * tips for new members", approved by Robert on 5 Dec 2026).
 *
 * What it proves:
 * - a member in their first two weeks sees "New here? Three things worth knowing" on Home with its
 *   three tips, and Hide these tips takes the box away for good, after a reload too;
 * - a hint in place (H7 on Write) shows once with Got it, Got it moves the focus to the heading it
 *   explains and the hint never comes back;
 * - opening a page twice on one day counts the hint's day once;
 * - staff switching the tips off takes the Home box away;
 * - Home with the box in has no serious axe issue at phone and desktop width.
 * The rules themselves (three days at most, who may switch, nobody reads another member's tips)
 * are in supabase/tests/database/490-member-hints.test.sql and src/features/tips/lib/.
 * Test data: the seed's adult_writer, made on the day the database was reset, so it is on day 1
 * of its two weeks. The seed keeps the tips switched off for the older tests; this spec switches
 * them on and puts everything back in SQL afterwards.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';

/** Clears the writer's tips and sets the switch (on while the spec runs, off as the seed left it). */
function resetTips(isOn: boolean) {
  runSql(`delete from public.member_hints where user_id = '${writerId}';
    update public.feature_flags set is_enabled = ${isOn} where key = 'member_tips';`);
}

/** Reads one of the writer's tips from the database: how many days it showed and whether it closed. */
function readHint(hintKey: string): string {
  return runSql(`select coalesce((select times_shown || ',' || (closed_at is not null)
    from public.member_hints where user_id = '${writerId}' and hint_key = '${hintKey}'), 'none');`).trim();
}

/** Opens an address as adult_writer reading in English, in a fresh browser context. */
async function openAsWriter(browser: Browser, address: string, width = 1440) {
  // Other specs leave the persona reading in Romanian; this one checks the English words.
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('tips for new members (board A16)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => resetTips(true));
  test.afterAll(() => resetTips(false));

  test('the Home box shows three tips and Hide these tips takes it away for good', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, '/');
    const box = page.getByRole('region', { name: 'Tips for new members' });
    await expect(
      box.getByRole('heading', { name: 'New here? Three things worth knowing' }),
    ).toBeVisible();
    await expect(box.getByRole('listitem')).toHaveCount(3);
    await expect(box.getByRole('link', { name: 'Browse genres' })).toHaveAttribute(
      'href',
      /\/discover$/,
    );
    await box.getByRole('button', { name: 'Hide these tips' }).click();
    await expect(box).toHaveCount(0);
    // The answer is kept for the member, so a reload (or another browser) shows no box.
    await expect.poll(() => readHint('home_tips')).toBe('0,true');
    await page.reload();
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Tips for new members' })).toHaveCount(0);
    await page.context().close();
  });

  test('a hint in place shows once a day and Got it moves the focus to what it explains', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, '/write');
    const hint = page.getByRole('note').filter({ hasText: 'Stuck on a scene?' });
    await expect(hint).toBeVisible();
    await expect(hint.getByRole('link', { name: 'Writing guides' })).toBeVisible();
    // A second visit on the same day counts the same day.
    await expect.poll(() => readHint('write_guides')).toBe('1,false');
    await page.reload();
    await expect(hint).toBeVisible();
    await expect.poll(() => readHint('write_guides')).toBe('1,false');
    await hint.getByRole('button', { name: 'Got it' }).click();
    await expect(hint).toHaveCount(0);
    await expect(page.locator('#write-heading')).toBeFocused();
    await expect.poll(() => readHint('write_guides')).toBe('1,true');
    await page.reload();
    await expect(page.locator('#write-heading')).toBeVisible();
    await expect(page.getByRole('note').filter({ hasText: 'Stuck on a scene?' })).toHaveCount(0);
    await page.context().close();
  });

  test('staff switching the tips off takes the Home box away', async ({ browser }) => {
    runSql(`delete from public.member_hints where user_id = '${writerId}';
      update public.feature_flags set is_enabled = false where key = 'member_tips';`);
    const page = await openAsWriter(browser, '/');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Tips for new members' })).toHaveCount(0);
    await page.context().close();
    runSql(`update public.feature_flags set is_enabled = true where key = 'member_tips';`);
  });

  for (const width of [390, 1440] as const) {
    test(`Home with the tips has no serious axe issue at ${width} px`, async ({ browser }) => {
      runSql(`delete from public.member_hints where user_id = '${writerId}';
        update public.profiles set locale = 'en' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(
        page,
        { address: '/', width, theme: 'light', language: 'en' },
        async (opened) => {
          await expect(opened.getByRole('region', { name: 'Tips for new members' })).toBeVisible();
        },
      );
      await context.close();
    });
  }
});
