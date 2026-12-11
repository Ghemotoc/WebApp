/**
 * Plain-word filters on the search page in a real browser (SEARCH-2c, board A08b-SearchUnderstood
 * of the website new look).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "finished fantasy in french about <word>" is read as three filters (Fantasy, Completed,
 *   French), shown as chips above the stories, and only the left-over word is searched for: the
 *   heading drops the words and counts the stories ("1 story");
 * - pressing a chip's cross takes that filter off and remembers it in the address (`plain=`), so
 *   the page doesn't read it again; the other chips stay;
 * - a search with no filter words shows no chips;
 * - the page with chips passes axe at 390 and 1440 px, by day and at night.
 * The database rules (which words, longest phrase first, title matches win) are in
 * supabase/tests/database/494-search-plain-words.test.sql.
 * Test data: one completed All ages Fantasy story in French by teacher, removed afterwards.
 */
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';

// A made-up word no seeded story uses, so the only story found is this spec's.
const madeUpWord = 'zorblefang';
const title = `Les ${madeUpWord}s`;
const plainSearch = `finished fantasy in french about ${madeUpWord}`;
const address = `/search?q=${encodeURIComponent(plainSearch)}`;

/** Removes the spec's story and its chapter. */
function cleanUp() {
  runSql(`delete from public.chapters where code = 'under2e1';
    delete from public.stories where slug = 'understood-e2e';`);
}

/** One readable, completed Fantasy story in French with the made-up word in its title. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      genre_slugs, completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000007', 'understood-e2e', '${title}', 'x', 'fr',
      (select id from public.categories where slug = 'fiction'), '{fantasy}', 'completed',
      'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'under2e1', 1, 'Un', 'x', 1, 'published', 'Un', 'Texte.', 1, now()
    from public.stories where slug = 'understood-e2e';`);
}

test.describe('plain-word filters in search (SEARCH-2c)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('a search in plain words shows the filters it read as chips (A08b)', async ({ page }) => {
    await page.goto(address);
    const chips = page.getByRole('group', { name: 'Filters read from the search' });
    await expect(chips.getByRole('button', { name: 'Remove filter Fantasy' })).toBeVisible();
    await expect(chips.getByRole('button', { name: 'Remove filter Completed' })).toBeVisible();
    await expect(chips.getByRole('button', { name: 'Remove filter French' })).toBeVisible();
    // Only the left-over word was searched for, so the heading counts stories without words.
    await expect(page.getByRole('heading', { name: '1 story', exact: true })).toBeVisible();
    await expect(page.getByRole('link', { name: new RegExp(title) }).first()).toBeVisible();
  });

  test('pressing a chip takes that filter off and keeps the others', async ({ page }) => {
    await page.goto(address);
    const chips = page.getByRole('group', { name: 'Filters read from the search' });
    await chips.getByRole('button', { name: 'Remove filter French' }).click();
    // The address remembers the removed filter, so its words are searched for as words.
    await expect(page).toHaveURL(/[?&]plain=language(&|$)/);
    await expect(chips.getByRole('button', { name: 'Remove filter French' })).toHaveCount(0);
    await expect(chips.getByRole('button', { name: 'Remove filter Fantasy' })).toBeVisible();
    await expect(chips.getByRole('button', { name: 'Remove filter Completed' })).toBeVisible();
  });

  test('a search with no filter words shows no chips', async ({ page }) => {
    await page.goto(`/search?q=${madeUpWord}`);
    await expect(page.getByRole('heading', { name: `1 story for “${madeUpWord}”` })).toBeVisible();
    await expect(page.getByRole('group', { name: 'Filters read from the search' })).toHaveCount(0);
  });

  for (const width of [390, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`the chips have no serious axe issue at ${width} px, ${theme}`, async ({ page }) => {
        await checkScreen(page, { address, width, theme, language: 'en' }, async () => {
          await expect(
            page.getByRole('button', { name: 'Remove filter Fantasy' }).first(),
          ).toBeVisible();
        });
      });
    }
  }
});
