/**
 * A shared link's preview in the sharer's language, in a real browser (story S1-E18-35; Robert,
 * 24 Dec 2026: "The link previews also need to be localised and translated").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - Share on the Swedish site copies a link that names Swedish and nothing else;
 * - an app that reads that link gets Swedish words around the writer's own title, and the plain
 *   address as the page's main one;
 * - whoever opens the link reads the site in their own language, and nothing about it is saved;
 * - in English the link stays plain, and the preview is in the story's language;
 * - once staff close Swedish, the same link's preview is in English.
 * Test data: adult_writer's English story "The Salt Mine", removed afterwards. The spec opens the
 * released languages and closes them again; the workers run one at a time, so no other spec sees it.
 */
import type { Browser, Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

const slug = 'salt-mine-e2e';
const storyPath = `/s/${slug}`;

/** Removes the story. */
function cleanUp() {
  runSql(`delete from public.stories where slug = '${slug}';`);
}

/** An English mystery with one published chapter. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      genre_slugs, completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${slug}', 'The Salt Mine', '', 'en',
      (select id from public.categories where slug = 'fiction'), '{mystery}', 'ongoing', 'all_ages',
      now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'saltmin1', 1, 'One', 'x', 5, 'published', 'One', 'The lamp went out.', 5,
      now()
    from public.stories where slug = '${slug}';`);
}

/** Opens an address as a visitor whose browser is in one language. */
async function visit(browser: Browser, locale: string, path: string): Promise<Page> {
  const context = await browser.newContext({
    locale,
    permissions: ['clipboard-read', 'clipboard-write'],
  });
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** One meta tag's content in a page's HTML. */
function meta(html: string, name: string): string {
  return new RegExp(`(?:property|name)="${name}" content="([^"]*)"`).exec(html)?.[1] ?? '';
}

test.describe('a shared link’s preview follows the sharer’s language (S1-E18-35)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    openReleasedLanguages();
    seedStory();
  });
  test.afterAll(() => {
    cleanUp();
    closeReleasedLanguages();
  });

  test('Share on the Swedish site copies a link that names Swedish', async ({ browser }) => {
    const page = await visit(browser, 'sv-SE', storyPath);
    await page.getByRole('button', { name: 'Dela berättelsen The Salt Mine' }).first().click();
    const dialog = page.getByRole('dialog');
    await expect(dialog).toContainText('Länken är kopierad.');
    const copied = await page.evaluate(() => navigator.clipboard.readText());
    expect(new URL(copied).pathname).toBe(storyPath);
    expect(new URL(copied).search).toBe('?lang=sv');
  });

  test('the preview of that link is in Swedish, with the writer’s title as it is', async ({
    request,
  }) => {
    const html = await (await request.get(`${storyPath}?lang=sv`)).text();
    expect(meta(html, 'og:title')).toContain('The Salt Mine');
    expect(meta(html, 'og:description')).toMatch(/^Skönlitteratur av .+\. Läs gratis på .+\.$/);
    expect(html).toMatch(new RegExp(`<link rel="canonical" href="[^"?]*${storyPath}">`));
    // Facebook reads the preview from the shared address, so that one keeps the language.
    expect(new URL(meta(html, 'og:url')).search).toBe('?lang=sv');
  });

  test('the person who opens it reads the site in their own language', async ({ browser }) => {
    const page = await visit(browser, 'en-GB', `${storyPath}?lang=sv`);
    await expect(
      page.getByRole('button', { name: 'Share the story The Salt Mine' }).first(),
    ).toBeVisible();
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
    const saved = await page.evaluate((key) => localStorage.getItem(key), LANGUAGE_STORAGE_KEY);
    expect(saved).not.toBe('sv');
  });

  test('an English reader shares the plain link, whose preview is in the story’s language', async ({
    browser,
    request,
  }) => {
    const page = await visit(browser, 'en-GB', storyPath);
    await page.getByRole('button', { name: 'Share the story The Salt Mine' }).first().click();
    await expect(page.getByRole('dialog')).toContainText('Link copied.');
    const copied = await page.evaluate(() => navigator.clipboard.readText());
    expect(new URL(copied).search).toBe('');
    const html = await (await request.get(storyPath)).text();
    expect(meta(html, 'og:description')).toMatch(/^Mystery by .+\. Read free on .+\.$/);
  });

  test('a language staff closed gives an English preview', async ({ request }) => {
    closeReleasedLanguages();
    const html = await (await request.get(`${storyPath}?lang=sv`)).text();
    expect(meta(html, 'og:description')).toMatch(/^Mystery by .+\. Read free on .+\.$/);
  });
});
