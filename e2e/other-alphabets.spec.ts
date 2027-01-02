/**
 * Words in Hebrew, Arabic and Chinese, in a real browser (stories S1-E18-45 and S1-E18-51).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a forum post in Hebrew starts at the right with its full stop at the left end, an English
 *   paragraph in the same post starts at the left, and a Hebrew list has its bullets at the right;
 * - the reply box does the same while somebody types;
 * - a quote in a comment in Arabic starts at the right, with its line on that side;
 * - a Hebrew stage direction stands upright, an English one keeps its italics;
 * - both pages pass axe at 390 and 1440 px, light and night.
 * Test data: one thread of teacher's and one play chapter with a comment, removed before and after.
 */
import { type Browser, type Locator, type Page } from '@playwright/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const threadTitle = 'Other alphabets e2e letters';
const teacherId = '00000000-0000-4000-8000-000000000007';
const writerId = '00000000-0000-4000-8000-000000000001';
const storyId = '00000000-0000-4000-9000-000000000002';
const chapterCode = 'alphabet';
const chapterAddress = `/s/the-girl-who-fixed-radios-seed02/${chapterCode}`;

const hebrewWords = 'קראתי את הפרק הראשון.';
const englishWords = 'I read the first chapter.';
const postBody = `${hebrewWords}\n\n${englishWords}\n\n- שלום\n- עולם`;
const arabicQuote = 'كانت المحطة هادئة.';

/** Removes the thread and the chapter (its comment goes with it) and puts the seed state back. */
function cleanUp() {
  runSql(`delete from public.forum_threads where title = '${threadTitle}';
    delete from public.comments where chapter_id in
      (select id from public.chapters where code = '${chapterCode}');
    delete from public.chapters where code = '${chapterCode}';
    update public.stories set language_code = 'en' where id = '${storyId}';
    update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
}

/** Starts the thread as teacher, with Hebrew and English in one post. */
function startThread() {
  runSql(`with forum as (select id from public.forums where slug = 'first-chapters'),
    thread as (
      insert into public.forum_threads (user_id, forum_id, title, last_post_number)
      select '${teacherId}', forum.id, '${threadTitle}', 1 from forum returning id)
    insert into public.forum_posts (user_id, thread_id, post_number, body)
    select '${teacherId}', thread.id, 1, '${postBody}' from thread;`);
}

/** Publishes a play chapter with a comment on words that have changed since. */
function publishPlay() {
  const body = '*The lift stops.*\n\n**MARA:** Eleven.\n\n**TEO:** Twelve.';
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, layout)
    values ('${storyId}', '${writerId}', '${chapterCode}', 91, 'One', '${body}', 8, 'published',
      'One', '${body}', 8, now(), 'play');
    update public.stories set first_published_at = coalesce(first_published_at, now()),
      last_chapter_published_at = now() where id = '${storyId}';
    insert into public.comments (user_id, chapter_id, body, paragraph_number, paragraph_key,
      quote_text, quote_start_offset, quote_end_block, quote_end_key, quote_end_offset)
    select '${teacherId}', id, '${hebrewWords}', 2, md5('earlier words'), '${arabicQuote}', 0, 2,
      md5('earlier words'), 18 from public.chapters where code = '${chapterCode}';`);
}

/** Opens a page as adult_writer, in English. */
async function openPage(browser: Browser, address: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Checks a page on a phone by night and on a computer by day: axe, and no sideways scroll.
 *
 * @param page - a signed-in page
 * @param address - the page to open
 */
async function checkBothThemes(page: Page, address: string) {
  await checkScreen(page, { address, width: 390, theme: 'night', language: 'en' });
  await checkScreen(page, { address, width: 1440, theme: 'light', language: 'en' });
}

/**
 * Measures where the first and the last sign of a text are drawn.
 *
 * @param words - the element that holds one line of text
 * @returns the gap in px between the text and each side of its element, and whether the last sign
 *   (the full stop) stands left of the first letter
 */
async function placeOf(words: Locator) {
  return words.evaluate((element) => {
    const range = document.createRange();
    range.selectNodeContents(element);
    const line = range.getBoundingClientRect();
    const box = element.getBoundingClientRect();
    const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
    const signs: DOMRect[] = [];
    for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
      const length = node.textContent?.length ?? 0;
      for (const at of [0, length - 1]) {
        range.setStart(node, at);
        range.setEnd(node, at + 1);
        signs.push(range.getBoundingClientRect());
      }
    }
    const firstLeft = signs.at(0)?.left ?? 0;
    const lastLeft = signs.at(-1)?.left ?? 0;
    return {
      gapLeft: line.left - box.left,
      gapRight: box.right - line.right,
      endsAtTheLeft: lastLeft < firstLeft,
    };
  });
}

/** The right edge of an element, in whole px. */
async function rightEdgeOf(element: Locator): Promise<number> {
  return element.evaluate((box) => Math.round(box.getBoundingClientRect().right));
}

test.describe('words in other alphabets', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    startThread();
    publishPlay();
  });
  test.afterAll(cleanUp);

  test('a post in Hebrew runs from right to left and an English paragraph in it does not', async ({
    browser,
  }) => {
    const page = await openPage(browser, '/forums/first-chapters');
    await page.getByRole('link', { name: threadTitle }).first().click();
    // Step 1: each paragraph decides for itself.
    const hebrew = await placeOf(page.getByText(hebrewWords, { exact: true }));
    expect(hebrew.gapRight).toBeLessThan(2);
    expect(hebrew.gapLeft).toBeGreaterThan(50);
    expect(hebrew.endsAtTheLeft).toBe(true);
    const english = await placeOf(page.getByText(englishWords, { exact: true }));
    expect(english.gapLeft).toBeLessThan(2);
    expect(english.endsAtTheLeft).toBe(false);
    // Both end at the same right edge, though a paragraph is narrower than the post.
    const list = page.getByRole('list').filter({ hasText: 'עולם' }).last();
    expect(await rightEdgeOf(page.getByText(hebrewWords, { exact: true }))).toBe(
      await rightEdgeOf(list),
    );
    // Step 2: the list's room for its bullets is on the right.
    await expect(list).toHaveCSS('padding-right', '24px');
    await expect(list).toHaveCSS('padding-left', '0px');
    // Step 3: the box turns while somebody types.
    const box = page.getByRole('textbox', { name: 'Reply' });
    await expect(box).toHaveCSS('direction', 'ltr');
    await box.fill(hebrewWords);
    await expect(box).toHaveCSS('direction', 'rtl');
    await checkBothThemes(page, page.url());
  });

  test('a quote in Arabic has its line at the right and its letters are not leaned', async ({
    browser,
  }) => {
    const page = await openPage(browser, chapterAddress);
    await page
      .getByText(/on an earlier version/)
      .first()
      .click();
    const quote = page.locator('.tmc-comment-quote').first();
    await expect(quote).toContainText(arabicQuote);
    await quote.scrollIntoViewIfNeeded();
    await expect(quote).toHaveCSS('border-right-width', '2px');
    await expect(quote).toHaveCSS('border-left-width', '0px');
    await expect(quote).toHaveCSS('font-synthesis-style', 'none');
    // The list under the chapter shows the same comment as soon as it has loaded, so the thread in
    // the side column is named.
    const thread = page.getByTestId('reader-side-column');
    const comment = await placeOf(thread.getByText(hebrewWords, { exact: true }));
    expect(comment.gapRight).toBeLessThan(2);
    expect(comment.endsAtTheLeft).toBe(true);
    await checkBothThemes(page, chapterAddress);
  });

  test('a stage direction stands upright in Hebrew and keeps its italics in English', async ({
    browser,
  }) => {
    const english = await openPage(browser, chapterAddress);
    await expect(english.locator('.tmc-play-direction')).toHaveCSS('font-style', 'italic');
    runSql(`update public.stories set language_code = 'he' where id = '${storyId}';`);
    const hebrew = await openPage(browser, chapterAddress);
    await expect(hebrew.locator('.tmc-play-direction')).toHaveCSS('font-style', 'normal');
  });
});
