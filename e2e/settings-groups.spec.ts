/**
 * Settings split into groups with a side menu, in a real browser (bundle PROFILE-1, 6 Nov 2026;
 * Robert, 11:21 UTC: Settings was "very long, you need to scroll a lot"; the seven groups of the
 * new look's boards J01 to J34 since NEWLOOK-12a).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - Settings opens on Profile, and the menu marks the open group;
 * - picking a group shows only its panels, changes the address and moves the focus to them;
 *   Back goes to the group before;
 * - an older link to one panel or an older group (/settings#teacher-badge, #download-my-stories,
 *   #appearance, #delete-account) opens the group that holds it now;
 * - the menu links to My reports;
 * - Plan (board J27) names the plan, compares the three plans with their prices and has no button
 *   that buys or asks for a card;
 * - the Account and Plan groups pass axe and nothing scrolls sideways at 390, 768 and 1440 px (Profile is checked by avatar-builder.spec.ts and usernames.spec.ts, the other
 *   groups by the specs that link to them: downloads-and-privacy, epic-s1-e13, epic-s1-e9 and
 *   delete-my-account).
 * Test data: the seed persona adult_writer, read only.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** Opens an address in English as adult_writer. */
async function openAsWriter(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext();
  runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('Settings groups (PROFILE-1, NEWLOOK-12a)', () => {
  test.afterAll(() => {
    runSql(`update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  });

  test('the menu opens one group at a time and the address follows', async ({ browser }) => {
    const page = await openAsWriter(browser, '/settings');
    const menu = page.getByRole('navigation', { name: 'Settings sections' });

    // The seven groups of the boards, in their order.
    await expect(menu.getByRole('link')).toHaveText([
      'Account',
      'Profile',
      'Reading and look',
      'Privacy and safety',
      'Notifications',
      'Plan',
      'Data and downloads',
      'Reports sent',
      'Certificates',
    ]);

    // Profile is open first (J01, "First screen"): the avatar is there, Privacy isn't.
    await expect(menu.getByRole('link', { name: 'Profile' })).toHaveAttribute(
      'aria-current',
      'true',
    );
    await expect(page.getByRole('region', { name: 'Avatar' })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Privacy' })).toHaveCount(0);

    // Picking Privacy and safety shows its panels, Messages included (J09), and moves the focus.
    await menu.getByRole('link', { name: 'Privacy and safety' }).click();
    await expect(page).toHaveURL(/\/settings#privacy$/);
    await expect(menu.getByRole('link', { name: 'Privacy and safety' })).toHaveAttribute(
      'aria-current',
      'true',
    );
    await expect(page.getByRole('region', { name: 'Privacy' })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Who can message you' })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Blocked accounts' })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Avatar' })).toHaveCount(0);
    await expect(page.locator('#settings-panel')).toBeFocused();

    // Back returns to Profile.
    await page.goBack();
    await expect(page.getByRole('region', { name: 'Avatar' })).toBeVisible();

    // The menu also leads to the reports and the certificates pages (G11b).
    await expect(menu.getByRole('link', { name: 'Reports sent' })).toHaveAttribute(
      'href',
      '/my-reports',
    );
    await expect(menu.getByRole('link', { name: 'Certificates' })).toHaveAttribute(
      'href',
      '/certificates',
    );
  });

  test('older links open the group that holds them now', async ({ browser }) => {
    const page = await openAsWriter(browser, '/settings#teacher-badge');
    const menu = page.getByRole('navigation', { name: 'Settings sections' });
    const openGroups = [
      ['/settings#teacher-badge', 'Profile', '#teacher-badge'],
      ['/settings#download-my-stories', 'Data and downloads', '#download-my-stories'],
      ['/settings#appearance', 'Reading and look', '#appearance'],
      ['/settings#delete-account', 'Account', '#delete-account'],
      ['/settings#language', 'Account', '#language'],
    ] as const;
    for (const [address, group, panel] of openGroups) {
      await page.goto(address);
      await expect(menu.getByRole('link', { name: group, exact: true })).toHaveAttribute(
        'aria-current',
        'true',
      );
      await expect(page.locator(panel)).toBeVisible();
    }
  });

  test('Plan compares the plans and sells nothing (J27)', async ({ browser }) => {
    const page = await openAsWriter(browser, '/settings#plan');
    const plan = page.getByRole('region', { name: 'Plan' });
    await expect(
      plan.getByText('Prices show what each plan will cost once payments start.'),
    ).toBeVisible();

    // Compare plans opens the table in place.
    const compare = plan.getByRole('button', { name: 'Compare plans' });
    await expect(compare).toHaveAttribute('aria-expanded', 'false');
    await compare.click();
    await expect(compare).toHaveAttribute('aria-expanded', 'true');
    const table = plan.getByRole('table', { name: 'Free, Pro and Premium compared' });
    await expect(table.getByRole('columnheader', { name: 'Premium' })).toBeVisible();
    await expect(table.getByRole('row', { name: /Reader or Writer/ })).toContainText(
      '€5.99 a month or €59 a year',
    );

    // Nothing can be bought yet: no button or link asks to pay, subscribe or give a card.
    await expect(plan.getByRole('button', { name: /buy|pay|subscribe|upgrade|card/i })).toHaveCount(
      0,
    );
    await expect(plan.getByRole('link', { name: /buy|pay|subscribe|upgrade|card/i })).toHaveCount(
      0,
    );
  });

  for (const view of everyView(['/settings#account', '/settings#plan'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = 'adult_writer';`,
      );
      await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
      await checkScreen(page, view);
    });
  }
});
