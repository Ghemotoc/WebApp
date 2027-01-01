/**
 * The end of a finished book offers the next one of its series, in a real browser (S1-E21-06,
 * board B06).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - after the last chapter of book 1 the main button is "Start book 2", with that book's title, its
 *   state and its place in the series, and it opens book 2's first chapter;
 * - at the end of the last book the button is "More by …", so nobody is sent back;
 * - a series that its writer keeps off the readers' pages offers no book;
 * - the end of the chapter passes axe and fits at 320, 390 and 1440 px, by day and at night.
 * Which books a reader may see by age is proved in supabase/tests/database/442-series.test.sql.
 * Test data: one chapter on each of adult_writer's two seed stories and a series of both, made in
 * SQL; deleted after, and the stories set back.
 */
import AxeBuilder from '@axe-core/playwright';
import type { Browser, Locator, Page } from '@playwright/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const firstBook = { id: '00000000-0000-4000-9000-000000000001', slug: 'statia-meteo-seed01' };
const secondBook = {
  id: '00000000-0000-4000-9000-000000000002',
  slug: 'the-girl-who-fixed-radios-seed02',
};
const bothBooks = `('${firstBook.id}', '${secondBook.id}')`;

/** Takes the series and its chapters away and puts both stories back as the seed has them. */
function cleanUp() {
  runSql(`delete from public.story_series where slug = 'e2e-next-book';
    delete from public.notifications where story_id in ${bothBooks};
    delete from public.chapters where code in ('nextbk01', 'nextbk02');
    update public.stories set completion_status = 'ongoing', first_published_at = null,
      last_chapter_published_at = null where id in ${bothBooks};
    update public.profiles set locale = 'ro' where handle = 'teacher';`);
}

/** Makes the series "Salt Mine" with two finished books of one chapter each. */
function makeSeries() {
  runSql(`insert into public.chapters
      (story_id, user_id, code, position, status, published_title, published_body, first_published_at, is_last)
    values ('${firstBook.id}', '${writerId}', 'nextbk01', 1, 'published', 'The fifth winter',
        'She counted the lamps.', now(), true),
      ('${secondBook.id}', '${writerId}', 'nextbk02', 1, 'published', 'The choir',
        'The choir went down.', now(), true);
    update public.stories set first_published_at = now(), last_chapter_published_at = now(),
      completion_status = 'completed' where id in ${bothBooks};
    insert into public.story_series (user_id, name, slug)
    values ('${writerId}', 'Salt Mine', 'e2e-next-book');
    insert into public.story_series_stories (series_id, story_id, user_id, position)
    select series.id, books.story_id::uuid, series.user_id, books.place
    from public.story_series as series,
      (values ('${firstBook.id}', 1), ('${secondBook.id}', 2)) as books (story_id, place)
    where series.slug = 'e2e-next-book';`);
}

/** Opens an address as teacher, an adult who isn't the writer, in English. */
async function openAsReader(browser: Browser, address: string, theme = 'light'): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = 'teacher';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  await context.addInitScript(
    ([languageKey, themeKey, chosen]) => {
      localStorage.setItem(languageKey, 'en');
      localStorage.setItem(themeKey, chosen);
    },
    [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY, theme] as const,
  );
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Where a part stands on the page, in pixels. */
function placeOf(part: Locator): Promise<DOMRect> {
  return part.evaluate((element) => element.getBoundingClientRect());
}

test.describe('the end of a finished book in a series', () => {
  test.beforeEach(() => {
    cleanUp();
    makeSeries();
  });
  test.afterEach(cleanUp);

  test('the last chapter of book 1 leads to the first chapter of book 2', async ({ browser }) => {
    const page = await openAsReader(browser, `/s/${firstBook.slug}/nextbk01`);
    const start = page.getByRole('link', { name: 'Start book 2', exact: true });
    await expect(start).toBeVisible();
    await expect(page.getByText(/Completed · Book 2 of Salt Mine$/)).toBeVisible();
    await expect(
      page.locator('[data-chapter-end]').getByRole('link', { name: /^More by/ }),
    ).toHaveCount(0);
    await start.click();
    await expect(page).toHaveURL(new RegExp(`/s/${secondBook.slug}/nextbk02$`));
    await expect(page.getByText('The choir went down.')).toBeVisible();
  });

  test('the last book of the series leads to the writer’s other stories', async ({ browser }) => {
    const page = await openAsReader(browser, `/s/${secondBook.slug}/nextbk02`);
    await expect(
      page.locator('[data-chapter-end]').getByRole('link', { name: 'More by Lia Scrie' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: /^Start book/ })).toHaveCount(0);
  });

  test('a series the writer keeps off the readers’ pages offers no book', async ({ browser }) => {
    runSql(
      `update public.story_series set shows_on_reader_page = false where slug = 'e2e-next-book';`,
    );
    const page = await openAsReader(browser, `/s/${firstBook.slug}/nextbk01`);
    await expect(
      page.locator('[data-chapter-end]').getByRole('link', { name: 'More by Lia Scrie' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: /^Start book/ })).toHaveCount(0);
  });

  test('the button and its book share a row of their own, one under the other on a phone', async ({
    browser,
  }) => {
    const page = await openAsReader(browser, `/s/${firstBook.slug}/nextbk01`);
    const start = page.getByRole('link', { name: 'Start book 2', exact: true });
    const like = page.locator('[data-chapter-end]').getByRole('button').first();
    const title = page.locator('[data-chapter-end]').locator(`a[href="/s/${secondBook.slug}"]`);
    for (const { width, isBeside } of [
      { width: 1440, isBeside: true },
      { width: 390, isBeside: false },
    ]) {
      await page.setViewportSize({ width, height: 900 });
      await expect(start).toBeVisible();
      const likeBox = await placeOf(like);
      const startBox = await placeOf(start);
      const titleBox = await placeOf(title);
      // Under Like, at the same left edge.
      expect(startBox.top).toBeGreaterThanOrEqual(likeBox.bottom);
      expect(Math.abs(startBox.left - likeBox.left)).toBeLessThan(1);
      // The title stands beside the button, or under it where there is no room.
      if (isBeside) expect(titleBox.left).toBeGreaterThan(startBox.right);
      else expect(titleBox.top).toBeGreaterThanOrEqual(startBox.bottom);
    }
  });

  for (const theme of ['light', 'night']) {
    test(`the offer passes axe and fits the screen, ${theme}`, async ({ browser }) => {
      const page = await openAsReader(browser, `/s/${firstBook.slug}/nextbk01`, theme);
      await page.emulateMedia({ reducedMotion: 'reduce' });
      for (const width of [320, 390, 1440]) {
        await page.setViewportSize({ width, height: 900 });
        await expect(page.getByRole('link', { name: 'Start book 2', exact: true })).toBeVisible();
        const results = await new AxeBuilder({ page })
          .include('[data-chapter-end]')
          .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
          .analyze();
        expect(results.violations).toEqual([]);
        const contentWidth = await page.evaluate(() => document.documentElement.scrollWidth);
        expect(contentWidth).toBeLessThanOrEqual(width);
      }
    });
  }
});
