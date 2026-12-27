/**
 * A reader downloads a classic, in a real browser (story S1-E5-31, boards B29 and B29b).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor saves the whole book as an EPUB with its cover, publisher's page and every chapter,
 *   and one chapter as a PDF; no download counts as a read;
 * - a chapter that doesn't arrive means a plain message and no file, and Try again works;
 * - a classic that nobody checked has no button;
 * - the dialog passes axe and doesn't scroll sideways at 390, 768 and 1440 px, by day and at night,
 *   in Romanian and English.
 * Test data: two made-up classics, deleted afterwards with their writer; the switch goes back off.
 */
import { readFile } from 'node:fs/promises';

import { type Page } from '@playwright/test';
import JSZip from 'jszip';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expect, test } from './support/test';

const stamp = Date.now();
const checkedSlug = `checked-storm-${stamp}`;
const uncheckedSlug = `unchecked-storm-${stamp}`;
const authorSlug = `ada-stone-${stamp}`;
const chapterCount = 6;

/**
 * The SQL that adds one made-up classic with six chapters.
 *
 * @param slug - its address
 * @param place - 1 or 2, so the chapters' codes differ
 */
function bookSql(slug: string, place: number): string {
  // A chapter's code has eight letters and digits: the place, the end of the stamp, the number.
  const codeStart = `${place}${String(stamp).slice(-5)}`;
  return `
    insert into public.stories (user_id, slug, title, language_code, category_id, rating,
      first_published_at, last_chapter_published_at, classic_author_id)
    select id, '${slug}', 'The Storm', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now(),
      (select id from public.classic_authors where slug = '${authorSlug}')
    from public.profiles where handle = 'adult_writer';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select story.id, story.user_id, '${codeStart}' || lpad(number::text, 2, '0'), number,
      'Wind ' || number, 'x', 1, 'published', 'Wind ' || number,
      'The wind rose on day ' || number || '.', 6, now()
    from public.stories as story, generate_series(1, ${chapterCount}) as number
    where story.slug = '${slug}';
    insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
      first_published_year, added_by_user_id)
    select id, 'novel', 'en', 'The Storm, 1880', 'https://en.wikisource.org/wiki/The_Storm', 1880,
      (select id from public.profiles where handle = 'admin')
    from public.stories where slug = '${slug}';`;
}

/** Opens the book's page in English and presses Download. */
async function openDialog(page: Page) {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(`/s/${checkedSlug}`);
  await page.getByRole('button', { name: 'Download', exact: true }).click();
  const dialog = page.getByRole('dialog', { name: 'Download The Storm' });
  await expect(dialog).toBeVisible();
  return dialog;
}

test.describe('a reader downloads a classic (S1-E5-31)', () => {
  test.describe.configure({ mode: 'serial' });

  test.beforeAll(() => {
    runSql(`insert into public.classic_authors (name, slug, died_year)
        values ('Ada Stone ${stamp}', '${authorSlug}', 1890);
      ${bookSql(checkedSlug, 1)}
      ${bookSql(uncheckedSlug, 2)}
      select public.set_classic_download_check(id, public.classic_text_fingerprint(id), true, null,
        '{}') from public.stories where slug = '${checkedSlug}';
      update public.feature_flags set is_enabled = true where key = 'classic_downloads';`);
  });

  test.afterAll(() => {
    runSql(`update public.feature_flags set is_enabled = false where key = 'classic_downloads';
      delete from public.classic_works where story_id in
        (select id from public.stories where slug in ('${checkedSlug}', '${uncheckedSlug}'));
      delete from public.stories where slug in ('${checkedSlug}', '${uncheckedSlug}');
      delete from public.classic_authors where slug = '${authorSlug}';`);
  });

  test('a visitor saves the whole book as an EPUB, and it is not a read', async ({ page }) => {
    const recordedReads: string[] = [];
    page.on('request', (request) => {
      if (request.url().includes('record_chapter_read')) recordedReads.push(request.url());
    });
    const dialog = await openDialog(page);
    await expect(dialog.getByRole('radio', { name: 'The whole book' })).toBeChecked();
    await expect(dialog.getByText(`${chapterCount} chapters`)).toBeVisible();

    const arriving = page.waitForEvent('download');
    await dialog.getByRole('button', { name: 'Download EPUB' }).click();
    const download = await arriving;
    expect(download.suggestedFilename()).toBe('The Storm.epub');
    await expect(dialog.getByText('Saved as The Storm.epub')).toBeVisible();

    // What is inside: the cover, the publisher's page with the source, and every chapter.
    const book = await JSZip.loadAsync(await readFile(await download.path()));
    const publisherPage = await book.file('OEBPS/publisher.xhtml')?.async('string');
    expect(publisherPage).toContain('First published in 1880.');
    // The title comes with its site: a link says nothing on paper (LEGAL, 27 Dec 2026).
    expect(publisherPage).toContain('The Storm, 1880, Wikisource');
    expect(publisherPage).toContain('CC BY-SA 4.0');
    expect(book.file('OEBPS/images/cover.jpg')).not.toBeNull();
    for (let number = 1; number <= chapterCount; number += 1) {
      const chapter = await book.file(`OEBPS/chapter-${number}.xhtml`)?.async('string');
      expect(chapter).toContain(`The wind rose on day ${number}.`);
    }
    expect(recordedReads).toEqual([]);
  });

  test('a visitor saves one chapter as a PDF', async ({ page }) => {
    const dialog = await openDialog(page);
    await dialog.getByRole('radio', { name: 'One chapter' }).check();
    await dialog.getByLabel('Chapter', { exact: true }).selectOption('Chapter 2: Wind 2');
    await dialog.getByRole('radio', { name: /^PDF/ }).check();
    const arriving = page.waitForEvent('download');
    await dialog.getByRole('button', { name: 'Download PDF' }).click();
    const download = await arriving;
    expect(download.suggestedFilename()).toBe('The Storm, Chapter 2.pdf');
    const file = await readFile(await download.path());
    expect(file.subarray(0, 5).toString('latin1')).toBe('%PDF-');
  });

  test('a chapter that does not arrive means no file, and Try again works', async ({ page }) => {
    const dialog = await openDialog(page);
    let downloads = 0;
    page.on('download', () => (downloads += 1));
    await page.route('**/rpc/get_chapter', (route) => route.abort());
    await dialog.getByRole('button', { name: 'Download EPUB' }).click();
    await expect(dialog.getByRole('alert')).toContainText('No file was saved.');
    expect(downloads).toBe(0);

    await page.unroute('**/rpc/get_chapter');
    const arriving = page.waitForEvent('download');
    await dialog.getByRole('button', { name: 'Try again' }).click();
    await arriving;
    await expect(dialog.getByText('Saved as The Storm.epub')).toBeVisible();
  });

  test('a classic that nobody checked has no button', async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const answered = page.waitForResponse('**/rpc/classic_download');
    await page.goto(`/s/${uncheckedSlug}`);
    await answered;
    await expect(page.getByRole('link', { name: 'Start reading' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Download', exact: true })).toHaveCount(0);
  });

  for (const view of everyView([`/s/${checkedSlug}`])) {
    test(`the dialog passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view, async (shown) => {
        const name = view.language === 'ro' ? 'Descarcă' : 'Download';
        await shown.getByRole('button', { name, exact: true }).click();
        const oneChapter = view.language === 'ro' ? 'Un capitol' : 'One chapter';
        await shown.getByRole('radio', { name: oneChapter }).check();
      });
    });
  }
});
