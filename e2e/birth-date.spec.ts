/**
 * The date of birth at sign-up in a real browser (DOB-1, board H01d; it replaces S1-E2-02's
 * year of birth).
 *
 * What it proves:
 * - Day, Month and Year sit in one group named "Date of birth", with the false-date line;
 * - Create account with a part missing, or with 30 February, says so beside the group and stays;
 * - the "i" opens on keyboard focus and closes with Escape, keeping the focus;
 * - an under-13 date is refused with the decided wording and nothing is stored, and so is an
 *   under-18 date while adults_only is on (the March test);
 * - with the problem and the "i" showing, axe finds no serious issue at 390, 768 and 1440 px.
 * Test data: synthetic @example.com addresses; nothing is stored, which the test checks.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { bornYearsAgo, fillBirthDate } from './support/birthDate';
import { runSql } from './support/database';

/** Opens the sign-up form in English with the seeded working invite. */
async function openForm(page: Page) {
  await page.addInitScript(() => localStorage.setItem('interface-language', 'en'));
  await page.goto('/join/PERSONAS-TEST-INVITE');
  await expect(page.getByRole('form', { name: 'Join with email' })).toBeVisible();
}

/** Fills everything but the date of birth. */
async function fillTheRest(page: Page, address: string) {
  await page.getByLabel('Email', { exact: true }).fill(address);
  // A username made from the unique address (S1-E2-04): letters, digits and dots only.
  await page
    .getByRole('textbox', { name: 'Username' })
    .fill(address.replace(/@.*/, '').replace(/[^a-z0-9]+/g, '.'));
  await page.getByLabel('Password', { exact: true }).fill('a long and private passphrase');
  await page.getByLabel('Confirm password').fill('a long and private passphrase');
  await page.getByRole('checkbox').check();
}

/** How many accounts hold this address (0 when nothing was stored). */
function accountsWith(address: string) {
  return runSql(`select count(*) from auth.users where email = '${address}'`);
}

test('Day, Month and Year sit in one labelled group with the false-date line', async ({ page }) => {
  await openForm(page);
  const group = page.getByRole('group', { name: /Date of birth/ });
  await expect(group.getByLabel('Day', { exact: true })).toBeVisible();
  await expect(group.getByLabel('Month', { exact: true })).toBeVisible();
  await expect(group.getByLabel('Year', { exact: true })).toBeVisible();
  await expect(group.getByText('A false date of birth closes the account.')).toBeVisible();
});

test('a missing part, then 30 February, is said beside the group and nothing is sent', async ({
  page,
}) => {
  const address = `dob-parts-${Date.now()}@example.com`;
  await openForm(page);
  await fillTheRest(page, address);
  await page.getByLabel('Day', { exact: true }).fill('14');
  await page.getByLabel('Year', { exact: true }).fill('1990');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page.getByText('Fill in the day, the month and the year of birth.')).toBeVisible();
  await fillBirthDate(page, '1990-02-30');
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page.getByText(/This date doesn’t exist or is in the future/)).toBeVisible();
  expect(accountsWith(address)).toBe('0');
});

test('the "i" opens on focus and closes with Escape', async ({ page }) => {
  await openForm(page);
  const button = page.getByRole('button', { name: 'Why the date of birth is asked' });
  await button.focus();
  await expect(page.getByRole('tooltip')).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('tooltip')).toBeHidden();
  await expect(button).toBeFocused();
});

test('an under-13 date is refused and nothing is stored', async ({ page }) => {
  const address = `under13-${Date.now()}@example.com`;
  await openForm(page);
  await fillTheRest(page, address);
  await fillBirthDate(page, bornYearsAgo(10));
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(
    page.getByText('We don’t keep anything you typed. You can try again once you turn 13.'),
  ).toBeVisible();
  expect(accountsWith(address)).toBe('0');
});

test('while adults_only is on, an under-18 date is refused kindly and nothing is stored', async ({
  page,
}) => {
  const address = `teen-${Date.now()}@example.com`;
  await openForm(page);
  await fillTheRest(page, address);
  await fillBirthDate(page, bornYearsAgo(17));
  await page.getByRole('button', { name: 'Create account' }).click();
  await expect(page.getByText(/This early test is for invited adults only/)).toBeVisible();
  expect(accountsWith(address)).toBe('0');
});

for (const width of [390, 768, 1440]) {
  test(`axe: the date group with its problem and the open "i" at ${width} px`, async ({ page }) => {
    await page.setViewportSize({ width, height: 900 });
    await openForm(page);
    await page.getByRole('button', { name: 'Create account' }).click();
    await expect(page.getByText('Fill in the day, the month and the year of birth.')).toBeVisible();
    await page.getByRole('button', { name: 'Why the date of birth is asked' }).focus();
    await expect(page.getByRole('tooltip')).toBeVisible();
    // Let the page's entrance animation finish, so colours are measured at full strength.
    await page.evaluate(() =>
      Promise.all(document.getAnimations().map((animation) => animation.finished)),
    );
    // Reduce motion ends every animation at once, so axe measures the settled colours
    // (as in e2e/support/accessibility.ts; FINAL-1).
    await page.emulateMedia({ reducedMotion: 'reduce' });
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    expect(
      results.violations.filter((violation) =>
        ['serious', 'critical'].includes(violation.impact ?? ''),
      ),
    ).toEqual([]);
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      width,
    );
  });
}
