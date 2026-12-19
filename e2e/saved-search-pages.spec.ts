/**
 * Saved-search pages in a real browser (SAVED-1; Robert, 17 Dec 2026: every filtered Discover
 * result has one fixed address, "/discover/poetry/sad").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "/ro/discover/poetry/sad" opens the popular list with the form and mood fixed, headed with the
 *   words people search with ("Poezii și versuri: Trist", SEO-PASS-1), and passes axe;
 * - parts in the wrong order, "/ro/discover/sad/romance", are no saved search ("no such list").
 * Test data: none; the heading shows whatever stories the seed holds.
 */
import AxeBuilder from '@axe-core/playwright';

import { waitForAnimationsToFinish } from './support/animations';
import { expect, test } from './support/test';

test.describe('saved-search pages (SAVED-1)', () => {
  test('a form and a mood make one page headed with the search words', async ({ page }) => {
    await page.goto('/ro/discover/poetry/sad');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Poezii și versuri: Trist');
    // The page rises in; axe measures colours only once it has.
    await waitForAnimationsToFinish(page);
    const results = await new AxeBuilder({ page }).analyze();
    const serious = results.violations.filter(
      (violation) => violation.impact === 'serious' || violation.impact === 'critical',
    );
    expect(serious).toEqual([]);
  });

  test('a mood in front of a genre is no saved search', async ({ page }) => {
    await page.goto('/ro/discover/sad/romance');
    await expect(page.getByText('Nu există o astfel de listă.')).toBeVisible();
  });
});
