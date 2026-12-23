/**
 * The visitor's top menu, the footer and "More to try" in a real browser (S1-E11-100; Robert,
 * 23 Dec 2026, 14:02 UTC: approved the drawing "Top menu, footer and links").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - the Write menu opens with Enter, lists Plays, closes with Escape and gives the focus back;
 * - on a Romanian page the menu and the footer keep the visitor in Romanian;
 * - the footer has five columns in one row from 1200 px, three in a row from 768 px and two under
 *   it, and nothing scrolls sideways;
 * - "More to try" opens the next page;
 * - on a phone Log in has the corners of every other button.
 * Test data: none; the pages come from the migrations.
 */
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';

/** How many footer columns stand side by side at each width. */
const columnsInFirstRow = [
  { width: 1440, columns: 5 },
  { width: 1200, columns: 5 },
  { width: 1024, columns: 3 },
  { width: 768, columns: 3 },
  { width: 390, columns: 2 },
  { width: 320, columns: 2 },
] as const;

test.describe('the menu, the footer and More to try', () => {
  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('the Write menu works by keyboard and lists Plays', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/c/plays');
    const button = page.getByRole('banner').getByRole('button', { name: 'Write', exact: true });
    await button.focus();
    await page.keyboard.press('Enter');
    const plays = page.getByRole('banner').getByRole('menuitem', { name: 'Plays', exact: true });
    await expect(plays).toHaveAttribute('href', '/c/plays');
    await page.keyboard.press('Escape');
    await expect(plays).toBeHidden();
    await expect(button).toBeFocused();
  });

  test('on a Romanian page the menu and the footer stay in Romanian', async ({ page }) => {
    // The visitor chose Romanian, which wins over the English set for the other tests.
    await page.addInitScript(([key]) => localStorage.setItem(key, 'ro'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/ro/c/plays');
    await page.getByRole('banner').getByRole('button', { name: 'Scrie', exact: true }).click();
    await expect(
      page.getByRole('banner').getByRole('menuitem', { name: 'Piese de teatru', exact: true }),
    ).toHaveAttribute('href', '/ro/c/plays');
    const footer = page.getByRole('contentinfo');
    await expect(footer.getByRole('link', { name: 'Despre noi' })).toHaveAttribute(
      'href',
      '/ro/c/about',
    );
    await expect(footer.getByRole('link', { name: 'Atlasul poveștii' })).toHaveAttribute(
      'href',
      '/ro/help/how-to-story-atlas',
    );
  });

  for (const { width, columns } of columnsInFirstRow) {
    test(`at ${String(width)} px the footer shows ${String(columns)} columns in a row`, async ({
      page,
    }) => {
      await page.setViewportSize({ width, height: 900 });
      await page.goto('/ro/c/plays');
      const links = page.getByRole('contentinfo').getByRole('navigation');
      await expect(links).toHaveCount(5);
      // Columns whose tops are level with the first one's stand in its row.
      const tops = await links.evaluateAll((columnsFound) =>
        columnsFound.map((column) => Math.round(column.getBoundingClientRect().top)),
      );
      expect(tops.filter((top) => top === tops[0])).toHaveLength(columns);
      const spill = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(spill).toBeLessThanOrEqual(0);
    });
  }

  test('More to try on the Plays page opens the Write page', async ({ page }) => {
    await page.goto('/c/plays');
    const box = page.getByRole('region', { name: 'More to try' });
    await expect(box.getByRole('link')).toHaveCount(2);
    await box.getByRole('link', { name: 'Write Every layout in one editor' }).click();
    await expect(page).toHaveURL(/\/c\/write$/);
  });

  test('on a phone Log in has 12 px corners', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 800 });
    await page.goto('/c/plays');
    await expect(page.getByRole('banner').getByRole('link', { name: 'Log in' })).toHaveCSS(
      'border-radius',
      '12px',
    );
  });
});
