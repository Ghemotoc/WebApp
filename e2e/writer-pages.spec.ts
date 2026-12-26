/**
 * The page of a classic writer, /authors/<slug>, in a real browser (story S1-E5-17; Robert,
 * 26 Dec 2026, 10:06 UTC: a page "only if the writer has more than two works").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor comes from a book's page and from the search to the writer's page, reads the facts,
 *   the life and the works, and filters the works by kind;
 * - a writer with two works has no page, and the book's page keeps the small box;
 * - the address in another language shows the page in it, with the English life marked as English;
 * - nothing jumps while the page loads;
 * - it follows the look rules, has no serious axe issue and nothing overlaps at 320 to 1440 px.
 * What counts as a work, and for whom, is in supabase/tests/database/702-writer-pages.test.sql.
 * Test data: two made-up writers and their five books, owned by adult_writer; removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { expectStillWhileLoading } from './support/layoutShift';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { expect, test } from './support/test';

const pagePath = '/authors/ana-testescu-e2e';

/** Removes this spec's books, chapters and writers. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'wrpe2e%';
    delete from public.classic_works where story_id in
      (select id from public.stories where slug like 'writer-page-e2e-%');
    delete from public.stories where slug like 'writer-page-e2e-%';
    delete from public.classic_authors where slug in ('ana-testescu-e2e', 'ion-testescu-e2e');
    select public.refresh_story_row_entries();
    select public.refresh_classic_author_totals();`);
}

/** Ana with three books and a life in English, and Ion with two books. */
function seedWriters() {
  cleanUp();
  runSql(`insert into public.classic_authors
      (name, slug, birth_year, died_year, pronoun, lede_views, bio_views, fun_fact_views) values
      ('Ana Testescu', 'ana-testescu-e2e', 1850, 1901, 'she',
        '{"en": "Storyteller from a made-up town"}',
        '{"en": "She wrote about a lighthouse for thirty years."}', '{"en": "She kept bees."}'),
      ('Ion Testescu', 'ion-testescu-e2e', 1840, 1890, 'he', '{}', '{}', '{}');
    create temp table books (place int, title text, writer text, kind text);
    insert into books values
      (1, 'The keeper e2e', 'ana-testescu-e2e', 'novel'),
      (2, 'The lamp e2e', 'ana-testescu-e2e', 'novel'),
      (3, 'The young gull e2e', 'ana-testescu-e2e', 'fairy_tale'),
      (4, 'The cart e2e', 'ion-testescu-e2e', 'novel'),
      (5, 'The mill e2e', 'ion-testescu-e2e', 'novel');
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
    select profiles.id, 'writer-page-e2e-' || place, title, 'A tale.', 'en',
      (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages',
      now() - place * interval '1 hour', now(), classic_authors.id
    from books join public.classic_authors on classic_authors.slug = books.writer
      cross join public.profiles where profiles.handle = 'adult_writer';
    insert into public.classic_works
      (story_id, kind, original_language, source_title, source_url, added_by_user_id)
    select stories.id, books.kind::public.classic_kind, 'en', 'Made up', 'https://example.test',
      stories.user_id
    from books join public.stories on stories.slug = 'writer-page-e2e-' || books.place;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'wrpe2e0' || right(slug, 1), 1, 'One', 'Text.', 1, 'published', 'One',
      'Text.', 1, first_published_at
    from public.stories where slug like 'writer-page-e2e-%';
    select public.refresh_story_row_entries();
    select public.refresh_classic_author_totals();`);
}

/** Opens a page as a visitor whose browser reads in one language. */
async function openAsVisitor(browser: Browser, path: string, locale = 'en-US'): Promise<Page> {
  const page = await (await browser.newContext({ locale })).newPage();
  await page.goto(path);
  return page;
}

/** The writer's name at the top of the page. */
function nameHeading(page: Page) {
  return page.getByRole('heading', { level: 1, name: 'Ana Testescu' });
}

test.describe('the page of a classic writer (S1-E5-17)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedWriters);
  test.afterAll(cleanUp);

  test('a visitor comes from a book, reads about the writer and filters the works', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, '/s/writer-page-e2e-1');
    await page.getByRole('link', { name: 'Ana Testescu' }).first().click();
    await expect(page).toHaveURL(pagePath);
    await expect(nameHeading(page)).toBeVisible();
    await expect(page).toHaveTitle(/^Ana Testescu: life, fun fact and 3 works/);
    await expect(page.getByText('She wrote about a lighthouse for thirty years.')).toBeVisible();
    // With no reads yet, the first title stands under "Start here" and isn't repeated in the grid.
    const works = page.getByRole('region', { name: 'Her other works' });
    await expect(works.getByRole('listitem')).toHaveCount(2);
    await works.getByRole('button', { name: /^Fairy tales/ }).click();
    await expect(works.getByRole('listitem')).toHaveCount(1);
    await expect(works.getByRole('link', { name: /The young gull e2e/ })).toBeVisible();
    await page.context().close();
  });

  test('a search result names the writer with a link of its own', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/search?q=The%20keeper%20e2e');
    await page.getByRole('link', { name: 'Ana Testescu' }).first().click();
    await expect(page).toHaveURL(pagePath);
    await page.context().close();
  });

  test('a writer with two works has no page and no link to one', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/s/writer-page-e2e-4');
    await expect(page.getByText('Ion Testescu').first()).toBeVisible();
    await expect(page.locator('a[href*="/authors/"]')).toHaveCount(0);
    await page.goto('/authors/ion-testescu-e2e');
    await expect(page.getByText('This page isn’t here')).toBeVisible();
    await page.context().close();
  });

  test('the page is in the language of its address, a missing life in English', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, `/ro${pagePath}`, 'ro-RO');
    await expect(page.getByRole('heading', { name: 'Începe de aici' })).toBeVisible();
    const life = page.locator('[lang="en"]', { hasText: 'She wrote about a lighthouse' });
    await expect(life.first()).toBeVisible();
    await page.context().close();
  });

  for (const width of [390, 1440]) {
    test(`the page stays still while it loads at ${width} px on a slow connection`, async ({
      browser,
    }) => {
      const context = await browser.newContext({ viewport: { width, height: 900 } });
      await expectStillWhileLoading(await context.newPage(), pagePath);
      await context.close();
    });
  }

  test('nothing overlaps and the look rules hold, by day and at night', async ({ browser }) => {
    for (const width of [320, 390, 768, 1024, 1440]) {
      const page = await openAsVisitor(browser, pagePath);
      await page.setViewportSize({ width, height: 900 });
      await expect(nameHeading(page)).toBeVisible();
      await expectNoOverlaps(page, `${pagePath} at ${width} px`);
      await page.context().close();
    }
    await expectLookRulesByDayAndNight(browser, 'adult_writer', pagePath, async (page) => {
      await expect(nameHeading(page)).toBeVisible();
    });
  });

  for (const view of everyView([pagePath])) {
    test(`no serious axe issue at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
