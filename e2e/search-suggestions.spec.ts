/**
 * Typo fixes on the search page in a real browser (SEARCH-2a, boards A08b-SearchUnderstood and
 * A08c-SearchCorrected of the website new look).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a misspelt search that finds nothing shows the corrected search's stories, with "Showing
 *   results for …" and "Search for … instead" (board A08c);
 * - "Search for … instead" keeps the words as typed (?exact=1): nothing found, and "Did you mean"
 *   still offers the correction;
 * - a search that finds stories but holds a close spelling of a known word offers "Did you
 *   mean …?", which opens the corrected search (board A08b);
 * - the corrected page passes axe at 390 and 1440 px, by day and at night.
 * The database rules (which words, ratings, blocks, the word list's counts) are in
 * supabase/tests/database/492-search-suggestions.test.sql.
 * Test data: one All ages story of the spec's own by teacher, removed afterwards.
 */
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';

// Made-up words no seeded story uses, so the only close spelling is this spec's story.
const title = 'The Quillwhistle Orchidaceous';
// The typo changes a letter early in the word: a late one ("orchidaceos") shares the English
// stem "orchidac" with the title, so search would find the story without a correction.
const misspelt = 'orcidaceous';
const corrected = 'orchidaceous';
const shortened = 'quillwhist';

/** Removes the spec's story and its chapter. */
function cleanUp() {
  runSql(`delete from public.chapters where code = 'sugge2e1';
    delete from public.stories where slug = 'suggestions-e2e';`);
}

/** One readable story for everyone with the spec's words in its title. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000007', 'suggestions-e2e', '${title}', 'x', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'sugge2e1', 1, 'One', 'x', 1, 'published', 'One', 'Text.', 1, now()
    from public.stories where slug = 'suggestions-e2e';`);
}

test.describe('typo fixes in search (SEARCH-2a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('a misspelt search that finds nothing shows the corrected results (A08c)', async ({
    page,
  }) => {
    await page.goto(`/search?q=${misspelt}`);
    await expect(page.getByText(`Showing results for ${corrected}.`)).toBeVisible();
    await expect(page.getByRole('heading', { name: `1 story for “${corrected}”` })).toBeVisible();
    await expect(page.getByRole('link', { name: new RegExp(title) }).first()).toBeVisible();
    // The address keeps the words as typed.
    await expect(page).toHaveURL(new RegExp(`q=${misspelt}$`));
    // "Search for … instead" keeps them: nothing found, and the correction is still offered.
    await page.getByRole('link', { name: misspelt, exact: true }).click();
    await expect(page).toHaveURL(new RegExp(`q=${misspelt}&exact=1$`));
    await expect(
      page.getByRole('heading', { name: `No stories match “${misspelt}”` }),
    ).toBeVisible();
    await expect(page.getByText(`Did you mean ${corrected}?`)).toBeVisible();
  });

  test('a search that finds stories offers "Did you mean" (A08b)', async ({ page }) => {
    await page.goto(`/search?q=${shortened}`);
    await expect(page.getByRole('heading', { name: `1 story for “${shortened}”` })).toBeVisible();
    await page.getByRole('link', { name: 'quillwhistle', exact: true }).click();
    await expect(page).toHaveURL(/q=quillwhistle$/);
    await expect(page.getByRole('heading', { name: '1 story for “quillwhistle”' })).toBeVisible();
    await expect(page.getByText(/^Did you mean/)).toHaveCount(0);
  });

  for (const width of [390, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`the corrected results have no serious axe issue at ${width} px, ${theme}`, async ({
        page,
      }) => {
        await checkScreen(
          page,
          { address: `/search?q=${misspelt}`, width, theme, language: 'en' },
          async () => {
            await expect(page.getByText(`Showing results for ${corrected}.`)).toBeVisible();
          },
        );
      });
    }
  }
});
