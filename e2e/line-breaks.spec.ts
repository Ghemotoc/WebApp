/**
 * Where a line ends (S1-E20-20a; Robert, 31 Dec 2026): the one shared rule in src/styles/index.css.
 *
 * What it proves: headings get even lines and running text doesn't end on one short word, on a
 * public page and on a story page, while story text, buttons and fields keep their own lines. It
 * reads the style the browser uses, never the place where a line ends: fonts and browsers differ
 * (Quinn, 31 Dec 2026). That nothing runs off the screen is e2e/size-and-fit.spec.ts.
 * Persona: a visitor.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { runSql } from './support/database';

/** The adult writer's story of the seed that everybody can read (supabase/seed.sql). */
const adultWriterId = '00000000-0000-4000-8000-000000000001';
const storyId = '00000000-0000-4000-9000-000000000001';
const chapterCode = 'lineb001';

/** Removes this spec's chapter. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${chapterCode}';
    update public.stories set first_published_at = null, last_chapter_published_at = null where id = '${storyId}';`);
}

/** One published chapter with two paragraphs to read. */
function seedChapter() {
  cleanUp();
  const body = `'The rain came first.' || chr(10) || chr(10) || 'Then the whole town went quiet.'`;
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    values ('${storyId}', '${adultWriterId}', '${chapterCode}', 9, 'Rain', ${body}, 10,
      'published', 'Rain', ${body}, 10, now());`);
}

/**
 * Lists the line rules the visible elements of one kind use.
 *
 * @param page - the page
 * @param selector - the elements to look at
 * @returns each value once; an empty list when the page has no such element
 */
async function lineRulesOf(page: Page, selector: string): Promise<string[]> {
  await expect(page.locator(selector).first()).toBeAttached();
  return page
    .locator(selector)
    .evaluateAll((elements) => [
      ...new Set(
        elements.map((element) => getComputedStyle(element).getPropertyValue('text-wrap-style')),
      ),
    ]);
}

test.describe('where a line ends (S1-E20-20a)', () => {
  test.beforeAll(seedChapter);
  test.afterAll(cleanUp);

  test('headings and paragraphs of a public page follow the shared rule', async ({ page }) => {
    await page.goto('/c/about');
    await expect(page.locator('main h1')).toBeVisible();
    expect(await lineRulesOf(page, 'main h1, main h2')).toEqual(['balance']);
    expect(await lineRulesOf(page, 'main p:not(blockquote p, button p)')).toEqual(['pretty']);
    expect(await lineRulesOf(page, 'button')).toEqual(['auto']);
  });

  test('story text in the reader keeps its own lines, its title does not', async ({ page }) => {
    await page.goto(`/s/statia-meteo-seed01/${chapterCode}`);
    await expect(page.locator('.tmc-chapter-text')).toBeVisible();
    expect(await lineRulesOf(page, '.tmc-chapter-text p')).toEqual(['auto']);
    expect(await lineRulesOf(page, 'main h1')).toEqual(['balance']);
  });

  test('a search field keeps its own lines', async ({ page }) => {
    await page.goto('/search');
    expect(await lineRulesOf(page, 'main input')).toEqual(['auto']);
  });
});
