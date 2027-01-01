/**
 * The story page in a real browser (story S1-E20-13, board R8-StoryPage of the design review,
 * approved by Robert, 31 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor sees eight of fifteen chapters, every chapter's link is in the page all the same, and
 *   "Show 15 chapters" shows them;
 * - a reader with a place sees it on the card with the page's one main button, and "Show 10" moves
 *   the focus to the first chapter that appears;
 * - on a phone the button comes before the blurb, and "Add to a bookshelf" opens at the foot of the
 *   window, not of the page;
 * - the page passes the accessibility check by day and by night, on a phone, a tablet and a
 *   computer, in Romanian and English.
 * What it calls: the local database through runSql, and the personas of supabase/seed.sql.
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000007';
const storyId = 'e2e20130-0000-4000-9000-000000000001';
const storyAddress = '/s/fifteen-chapters-e2e1';

/** Removes this spec's story, and the reader's place in it. */
function cleanUp() {
  runSql(`
    delete from public.reading_positions where story_id = '${storyId}';
    delete from public.chapters where story_id = '${storyId}';
    delete from public.stories where id = '${storyId}';
    update public.profiles set locale = 'ro' where id = '${readerId}';`);
}

/** A story of fifteen chapters; the reader stopped at 93% of chapter 14. */
function seedStory() {
  runSql(`
    insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating,
                                first_published_at)
    values ('${storyId}', '${writerId}', 'fifteen-chapters-e2e1', 'The Salt Choir',
      'Every winter the choir sings at the bottom of the mine.', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
                                 published_title, published_body, first_published_at, last_published_at)
    select '${storyId}', '${writerId}', 'e2sp' || lpad(n::text, 4, '0'), n, 'Night ' || n, 'One.',
      'published', 'Night ' || n, 'One.', now() - interval '30 days', now() - interval '30 days'
    from generate_series(1, 15) as n;
    insert into public.reading_positions (user_id, story_id, chapter_id, percent, furthest_percent,
                                          device_kind)
    select '${readerId}', '${storyId}', id, 93, 93, 'computer'
    from public.chapters where story_id = '${storyId}' and position = 14;`);
}

/** Opens the story in English, as a visitor or as the reader with a place. */
async function openStory(
  browser: Browser,
  who: 'visitor' | 'reader',
  viewport = { width: 1440, height: 1000 },
): Promise<Page> {
  const context = await browser.newContext({ viewport });
  if (who === 'reader') {
    runSql(`update public.profiles set locale = 'en' where id = '${readerId}';`);
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  }
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(storyAddress);
  await expect(page.getByRole('heading', { level: 1, name: 'The Salt Choir' })).toBeVisible();
  return page;
}

test.describe('The story page (S1-E20-13)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory();
  });
  test.afterAll(cleanUp);

  test('a visitor sees eight chapters, and every link is in the page', async ({ browser }) => {
    const page = await openStory(browser, 'visitor');
    const chapters = page.getByRole('region', { name: 'Chapters' });
    await expect(chapters.getByRole('link')).toHaveCount(8);
    await expect(chapters.locator('a[href*="/e2sp"]')).toHaveCount(15);
    await chapters.getByRole('button', { name: 'Show 15 chapters' }).click();
    await expect(chapters.getByRole('link')).toHaveCount(15);
    await chapters.getByRole('button', { name: 'Show fewer chapters' }).click();
    await expect(chapters.getByRole('link')).toHaveCount(8);
    await page.context().close();
  });

  test('a reader goes on from the card, and Show 10 keeps the keyboard in the list', async ({
    browser,
  }) => {
    const page = await openStory(browser, 'reader');
    await expect(page.getByText('Chapter 14 · Night 14')).toBeVisible();
    await expect(page.getByRole('link', { name: 'Continue chapter 14' })).toHaveCount(1);
    const chapters = page.getByRole('region', { name: 'Chapters' });
    await expect(chapters.getByRole('link')).toHaveCount(5);
    await chapters.getByRole('button', { name: 'Show chapters 3 to 12' }).click();
    await expect(chapters.getByRole('link')).toHaveCount(15);
    await expect(chapters.getByRole('link', { name: 'Night 3', exact: true })).toBeFocused();
    await page.context().close();
  });

  test('on a phone the button comes first and the bookshelf panel stays on screen', async ({
    browser,
  }) => {
    const page = await openStory(browser, 'reader', { width: 390, height: 844 });
    const button = await page.getByRole('link', { name: 'Continue chapter 14' }).boundingBox();
    const blurb = await page.getByText('Every winter the choir').first().boundingBox();
    expect(button?.y).toBeLessThan(blurb?.y ?? 0);
    await page.getByRole('button', { name: 'Add to library' }).click();
    const panel = page.getByRole('dialog', { name: 'Add to a bookshelf' });
    await expect(panel).toBeInViewport({ ratio: 1 });
    // The library button is still on screen, so the page didn't jump away from it.
    await expect(page.getByRole('link', { name: 'Continue chapter 14' })).toBeInViewport();
    await page.context().close();
  });

  for (const view of everyView([storyAddress])) {
    test(`passes the accessibility check at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    });
  }
});
