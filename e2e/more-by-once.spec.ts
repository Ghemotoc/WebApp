/**
 * "More by" beside a classic shows each book once, in a real browser (story S1-E5-44, part 2).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the row holds the writer's other works in the book's language, without the book itself, and is
 *   the same on a page in another language;
 * - when nothing is left the row goes with its heading, and the box about the writer stays with its
 *   link to the works.
 * The rules themselves are in supabase/tests/database/726-more-by-once.test.sql.
 * Test data: a made-up writer with four books, owned by adult_writer; removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { runSql } from './support/database';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

/** Removes this spec's books and writer. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'mbye2e%';
    delete from public.stories where slug like 'more-by-e2e-%';
    delete from public.classic_authors where slug = 'vera-testescu-e2e';`);
}

/** The book in two copies, one other English work and one German work. */
function seedBooks() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, slug, birth_year, died_year)
      values ('Vera Testescu', 'vera-testescu-e2e', 1850, 1901);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
    select profiles.id, 'more-by-e2e-' || books.place, books.title, 'A tale.', books.language_code,
      (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(),
      now(), classic_authors.id
    from (values (1, 'The harbor e2e', 'en'), (2, 'The Harbor e2e', 'en'),
                 (3, 'The bridge e2e', 'en'), (4, 'Der Hafen e2e', 'de'))
           as books (place, title, language_code)
      cross join public.profiles cross join public.classic_authors
    where profiles.handle = 'adult_writer' and classic_authors.slug = 'vera-testescu-e2e';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'mbye2e0' || right(slug, 1), 1, 'One', 'Text.', 1, 'published', 'One',
      'Text.', 1, now()
    from public.stories where slug like 'more-by-e2e-%';`);
}

/** Opens a book as a visitor whose browser reads in one language, with every answer in. */
async function openBook(browser: Browser, place: number, language: string): Promise<Page> {
  const page = await (await browser.newContext({ locale: language })).newPage();
  await page.goto(`/s/more-by-e2e-${place}`);
  await expect(page.locator('html')).toHaveAttribute('lang', language);
  await page.waitForLoadState('networkidle');
  return page;
}

test.describe('"More by" shows each book once (S1-E5-44)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    openReleasedLanguages();
    seedBooks();
  });
  test.afterAll(() => {
    cleanUp();
    closeReleasedLanguages();
  });

  for (const language of ['en', 'de']) {
    test(`only the other English work stands beside an English book (page in ${language})`, async ({
      browser,
    }) => {
      const page = await openBook(browser, 1, language);
      const row = page.locator('section#more-by-writer');
      await expect(row).toBeVisible();
      await expect(row.locator('a[href*="/s/more-by-e2e-3"]').first()).toBeVisible();
      await expect(row.locator('a[href*="/s/more-by-e2e-2"]')).toHaveCount(0);
      await expect(row.locator('a[href*="/s/more-by-e2e-4"]')).toHaveCount(0);
      await page.context().close();
    });
  }

  test('with no other work in the book’s language the row goes and the link to the works stays', async ({
    browser,
  }) => {
    const page = await openBook(browser, 4, 'en');
    await expect(page.getByRole('heading', { name: /^More by/ })).toHaveCount(0);
    await expect(page.getByRole('link', { name: /classics$/ })).toBeVisible();
    await page.context().close();
  });
});
