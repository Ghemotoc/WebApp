/**
 * A book shows once on Read and on the home page, in a real browser (story S1-E20-05).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - no book stands in two of the page's rows, for a visitor in English and in Romanian;
 * - a genre's page still lists every one of its books, also those that a higher row shows on Read.
 * Test data: six stories of its own by adult_writer, all Romanian fiction and the newest there
 * are, so Read has books that belong in several rows. They are removed afterwards.
 */
import { type Page } from '@playwright/test';

import { runSql } from './support/database';
import { expect, test } from './support/test';

const adultWriterId = '00000000-0000-4000-8000-000000000001';

/** Removes this spec's stories and their chapters. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'onc%' and story_id in
      (select id from public.stories where slug like 'once-e2e-%');
    delete from public.stories where slug like 'once-e2e-%';`);
}

test.beforeAll(() => {
  cleanUp();
  // Finished fiction, just published: each belongs in Popular, in Fiction and in Completed.
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    select '${adultWriterId}', 'once-e2e-' || number, 'O singură dată ' || number, 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now()
    from generate_series(1, 6) as number;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'onc' || substr(md5(slug), 1, 5), 1, 'Unu', 'x', 1, 'published', 'Unu',
      'Text.', 1, now() from public.stories where slug like 'once-e2e-%';`);
});
test.afterAll(cleanUp);

/**
 * The books of the page's rows: each row's own list of story addresses.
 *
 * @param page - Read or the home page
 * @returns one list of addresses a row
 */
function booksOfRows(page: Page): Promise<string[][]> {
  return page.evaluate(() =>
    // A row is a labeled section with a list of covers; "aria-busy" marks one that still loads.
    [...document.querySelectorAll('main section[aria-labelledby]')]
      .map((row) => [
        ...new Set(
          [...row.querySelectorAll('ul > li a[href*="/s/"]')].map(
            (link) => new URL((link as HTMLAnchorElement).href).pathname,
          ),
        ),
      ])
      .filter((books) => books.length > 0),
  );
}

for (const path of ['/discover', '/ro/discover', '/', '/ro']) {
  test(`${path} shows no book in two rows`, async ({ page }) => {
    await page.goto(path);
    await expect.poll(async () => (await booksOfRows(page)).length).toBeGreaterThan(0);
    await expect(page.locator('main section[aria-busy="true"]')).toHaveCount(0);
    await page.waitForLoadState('networkidle');
    const books = (await booksOfRows(page)).flat();
    expect(books.filter((book, index) => books.indexOf(book) !== index)).toEqual([]);
  });
}

test('the genre page lists the books that Read shows in a higher row', async ({ page }) => {
  await page.goto('/ro/discover');
  const popular = page.getByRole('region', { name: 'Popular' }).first();
  await expect(popular.locator('a[href*="/s/once-e2e-"]').first()).toBeVisible();
  await page.goto('/ro/discover/c/fiction');
  await expect(page.locator('a[href*="/s/once-e2e-"]').first()).toBeVisible();
});
