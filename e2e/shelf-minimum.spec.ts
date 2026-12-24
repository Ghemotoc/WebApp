/**
 * A public row of stories never shows fewer than five (S1-E5-24), in a real browser.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, for a visitor on the Romanian home page and on Read:
 * - with one Romanian story in "Popular this week", the row fills up with stories in other
 *   languages, the Romanian one first;
 * - with one story in any language there is no row at all.
 * Test data: one Romanian story by a throwaway writer and five English ones (enoughStories.ts),
 * all removed afterwards.
 */
import { type Page } from '@playwright/test';

import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { addEnoughStories, removeEnoughStories } from './support/enoughStories';

/** Turns the first of the made stories into the Romanian one, read by more people than the rest. */
const oneIsRomanianSql = `
  update public.stories set language_code = 'ro', title = 'Casa de pe deal'
    where slug = 'enough-stories-1';
  update public.story_scores set score = 0.000002
    where story_id = (select id from public.stories where slug = 'enough-stories-1');`;

/** The row on the home page, by its Romanian title. */
function popularRow(page: Page) {
  return page.getByRole('region', { name: 'Populare săptămâna asta', exact: true });
}

/** Opens an address as a visitor who reads the site in Romanian. */
async function openInRomanian(page: Page, address: string): Promise<void> {
  await page.addInitScript((key) => localStorage.setItem(key, 'ro'), LANGUAGE_STORAGE_KEY);
  await page.goto(address);
  await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
}

test.describe('Public rows of stories (S1-E5-24)', () => {
  test.afterAll(removeEnoughStories);

  test('one Romanian story is joined by stories in other languages', async ({ page }) => {
    addEnoughStories({ count: 6 });
    runSql(oneIsRomanianSql);
    await openInRomanian(page, '/ro');
    const cards = popularRow(page).getByRole('listitem');
    await expect(cards).toHaveCount(6);
    await expect(cards.first()).toContainText('Casa de pe deal');
    // Read follows the same rule.
    await openInRomanian(page, '/ro/discover');
    const popular = page.getByRole('region', { name: 'Populare', exact: true });
    await expect(popular.getByRole('listitem').first()).toContainText('Casa de pe deal');
    await expect(popular.getByRole('link', { name: /Enough stories 2/ })).toBeVisible();
  });

  test('fewer than five stories in any language show no row', async ({ page }) => {
    addEnoughStories({ count: 4 });
    runSql(oneIsRomanianSql);
    await openInRomanian(page, '/ro');
    await page.waitForLoadState('networkidle');
    await expect(popularRow(page)).toHaveCount(0);
  });
});
