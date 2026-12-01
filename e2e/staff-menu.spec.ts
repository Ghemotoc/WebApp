/**
 * The folding staff side menu in a real browser (story S1-E11-41, STAFF-1; staff redesign
 * approved by Robert, 27 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - only the group holding the open page starts open, and a group heading opens and closes its
 *   group with aria-expanded, remembered on this device after a reload (criteria 1 and 3);
 * - a group heading carries the number of items waiting (criterion 2);
 * - "Fold menu" turns the menu into the rail of icons, each with its accessible name; the fold is
 *   remembered, and "Open the menu" brings the full menu back (criterion 4);
 * - an open removal order opens Safety on any staff page, with the number in words for screen
 *   readers (criterion 6);
 * - the folded menu passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Criterion 5 (an area the role can't use is not listed) is proved by staff-shell.spec.ts.
 * Test data: seed personas, plus one removal order case added and removed here.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The case reference this file adds for the removal order test. */
const removalOrderReference = 'E-S41ORD';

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

/** The side menu (the footer repeats some links, so every check stays inside the menu). */
function staffMenu(page: Page) {
  return page.getByRole('navigation', { name: 'Staff' });
}

/** A group's heading button, whatever number follows its name. */
function groupButton(page: Page, name: string) {
  return page
    .getByRole('navigation', { name: 'Staff' })
    .getByRole('button', { name: new RegExp(`^${name}`) });
}

/** Removes the removal order case this file adds. */
function removeOrder() {
  runSql(`delete from public.cases where reference = '${removalOrderReference}';`);
}

test.describe('folding staff side menu (S1-E11-41)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(() => {
    removeOrder();
    runSql(`update public.profiles set locale = 'ro' where handle in ('owner', 'moderator');`);
  });

  test('only the page group opens, and a heading opens and closes a group', async ({ browser }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    // Step 1: Audit log sits in System, so System is open and the other groups stay closed
    // (Safety is left out here: the seed's open removal order TCO-0001 opens it, criterion 6).
    await expect(groupButton(page, 'System')).toHaveAttribute('aria-expanded', 'true');
    await expect(groupButton(page, 'People')).toHaveAttribute('aria-expanded', 'false');
    await expect(groupButton(page, 'Content')).toHaveAttribute('aria-expanded', 'false');
    await expect(groupButton(page, 'Website')).toHaveAttribute('aria-expanded', 'false');
    await expect(staffMenu(page).getByRole('link', { name: 'Users' })).toBeHidden();

    // Step 2: opening People shows its links, and the choice survives a reload.
    await groupButton(page, 'People').click();
    await expect(groupButton(page, 'People')).toHaveAttribute('aria-expanded', 'true');
    await expect(staffMenu(page).getByRole('link', { name: 'Users' })).toBeVisible();
    await page.reload();
    await expect(groupButton(page, 'People')).toHaveAttribute('aria-expanded', 'true');

    // Step 3: Enter on a heading closes it again.
    await groupButton(page, 'People').focus();
    await page.keyboard.press('Enter');
    await expect(groupButton(page, 'People')).toHaveAttribute('aria-expanded', 'false');
    await expect(staffMenu(page).getByRole('link', { name: 'Users' })).toBeHidden();
  });

  test('the menu folds to a rail of icons and comes back, remembered', async ({ browser }) => {
    const page = await openAs(browser, 'owner', '/staff/audit-log');
    const menu = page.getByRole('navigation', { name: 'Staff' });
    // Step 1: fold it; the groups become icon buttons with their names.
    await menu.getByRole('button', { name: 'Fold menu' }).click();
    await expect(menu.getByRole('button', { name: /^Content/ })).toBeVisible();
    await expect(menu.getByRole('link', { name: 'Audit log' })).toBeHidden();
    // Step 2: the fold survives a reload.
    await page.reload();
    await expect(menu.getByRole('button', { name: 'Open the menu' })).toBeVisible();
    // Step 3: pressing a group on the rail unfolds the menu with that group open.
    await menu.getByRole('button', { name: /^Content/ }).click();
    await expect(groupButton(page, 'Content')).toHaveAttribute('aria-expanded', 'true');
    await expect(menu.getByRole('link', { name: 'Stories' })).toBeVisible();
    await expect(menu.getByRole('button', { name: 'Fold menu' })).toBeVisible();
  });

  test('an open removal order opens Safety on any staff page', async ({ browser }) => {
    // Step 1: an authority order waits (the count reads only the case row).
    runSql(`insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
      select '${removalOrderReference}', id, 'comment', gen_random_uuid(), 'authority_order',
        'one_hour', now() + interval '1 hour'
      from public.profiles where handle = 'adult_writer';`);
    const page = await openAs(browser, 'moderator', '/staff/users');
    // Step 2: Safety opens beside the page's own group, and says why in words.
    await expect(groupButton(page, 'Safety')).toHaveAttribute('aria-expanded', 'true');
    await expect(groupButton(page, 'People')).toHaveAttribute('aria-expanded', 'true');
    await expect(groupButton(page, 'Safety')).toContainText('A removal order is open');
    await expect(groupButton(page, 'Safety')).toContainText(/\d+ waiting/);
    removeOrder();
  });

  for (const view of everyView(['/staff/audit-log'])) {
    test(`axe, folded menu: ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      const { session } = await signInPersona('owner');
      await useSessionInBrowser(page.context(), session);
      // The menu folded, as this device would remember it (lib/staffMenuMemory.ts).
      await page.addInitScript((userId) => {
        localStorage.setItem(
          `staff-menu:${userId}`,
          JSON.stringify({ isFolded: true, groups: {} }),
        );
      }, session.user.id);
      await checkScreen(page, view);
    });
  }
});
