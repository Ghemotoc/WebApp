/**
 * release-checklist.spec: the lines of Robert's pre-release checklist (NEWLOOK-QA, 11 Dec 2026)
 * that only a browser can prove and no earlier spec covers: "Unicode and special characters".
 *
 * What it proves: a story title, a chapter, a bio and a comment holding emoji, Japanese, Greek,
 * Arabic, an em dash and Romanian ș and ț show exactly as written on the story page, in the reader
 * and on the profile, at 390 and 1440 px, with nothing scrolling sideways.
 *
 * People: the long writer from e2e/support/longContent.ts (a throwaway adult member).
 * Data: one story and chapter of its own, made with SQL and removed at the end.
 * Who runs it: CI's e2e shards, and the Mac's release run.
 */
import { type Browser, type Page } from '@playwright/test';

import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import {
  ensureTestMember,
  longHandle,
  longWriterEmail,
  signInTestMember,
} from './support/longContent';
import { elementsPastTheEdge } from './support/pastTheEdge';

/** The writer's user ID, as SQL. */
const writerIdSql = `(select id from auth.users where email = '${longWriterEmail}')`;

/** The story's address and chapter code (chapters_code_shape: eight letters or digits). */
const unicodeSlug = 'release-checklist-unicode';
const unicodeChapter = 'unicode1';

/** The texts, each mixing scripts, emoji and punctuation a keyboard can make. */
const texts = {
  title: 'Lumina — 灯台の夜 · Φάρος 🌊 și țărmul',
  chapterTitle: 'Capitolul unu — «Начало» 🌙',
  body: 'Valurile au venit noaptea — 波が来た. Η θάλασσα ήταν ήσυχη. البحر هادئ 🐚 Știa și țărmul.',
  bio: 'Scriu despre mare 🌊 — 海 · θάλασσα · ș ț ă î â',
  comment: 'Ce frumos ❤️ — 好き! Ωραίο. رائع 👏',
};

/** SQL text, with each single quote doubled. */
function sqlText(text: string): string {
  return `'${text.replace(/'/g, "''")}'`;
}

/** Makes the story, its chapter, a comment and the writer's bio. */
function seedUnicodeStory(): void {
  removeUnicodeStory();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values (${writerIdSql}, '${unicodeSlug}', ${sqlText(texts.title)}, 'Unicode.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, '${unicodeChapter}', 1, ${sqlText(texts.chapterTitle)}, 'x', 20, 'published',
      ${sqlText(texts.chapterTitle)}, ${sqlText(texts.body)}, 20, now()
    from public.stories where slug = '${unicodeSlug}';
    insert into public.comments (user_id, chapter_id, body)
    select ${writerIdSql}, id, ${sqlText(texts.comment)} from public.chapters where code = '${unicodeChapter}';
    update public.profiles set bio = ${sqlText(texts.bio)} where id = ${writerIdSql};`);
}

/** Removes the story and empties the bio again. */
function removeUnicodeStory(): void {
  runSql(`delete from public.comments where chapter_id in (select id from public.chapters
      where code = '${unicodeChapter}');
    delete from public.chapters where code = '${unicodeChapter}';
    delete from public.stories where slug = '${unicodeSlug}';
    update public.profiles set bio = '' where id = ${writerIdSql};`);
}

/**
 * Opens a page signed in as the long writer, in English, by day.
 *
 * @param browser - the test's browser
 * @param width - the window width
 * @returns the page
 */
async function openAsWriter(browser: Browser, width: number): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await signInTestMember(context, longWriterEmail);
  await context.addInitScript(
    ([languageKey, themeKey]) => {
      localStorage.setItem(languageKey, 'en');
      localStorage.setItem(themeKey, 'light');
    },
    [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY] as const,
  );
  return context.newPage();
}

/**
 * Opens an address and waits until its loading shapes are gone.
 *
 * @param page - the page
 * @param address - the address
 */
async function openSettled(page: Page, address: string): Promise<void> {
  await page.goto(address);
  await expect(page.locator('main')).toBeVisible();
  await page.waitForLoadState('networkidle');
  await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 15_000 });
}

/**
 * Fails when some text isn't on the page exactly as written, or the page scrolls sideways.
 *
 * @param page - the page, settled
 * @param expected - the texts that must show
 * @param where - what the message calls the view
 */
async function expectExactTexts(page: Page, expected: string[], where: string): Promise<void> {
  const pageText = (await page.locator('main').innerText()).replace(/\s+/g, ' ');
  for (const text of expected) {
    expect(pageText, `${where} shows "${text}" exactly`).toContain(text);
  }
  const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
  const windowWidth = page.viewportSize()?.width ?? 0;
  const culprits = pageWidth > windowWidth ? await elementsPastTheEdge(page) : '';
  expect(pageWidth, `${where} scrolls sideways: ${culprits}`).toBeLessThanOrEqual(windowWidth);
}

test.describe('the release checklist: text in any script (NEWLOOK-QA)', () => {
  test.beforeAll(() => {
    ensureTestMember(longWriterEmail, longHandle);
    seedUnicodeStory();
  });
  test.afterAll(removeUnicodeStory);

  test('emoji, other scripts, an em dash and ș ț show exactly on the story page, in the reader and on the profile', async ({
    browser,
  }) => {
    test.setTimeout(120_000);
    for (const width of [390, 1440]) {
      const page = await openAsWriter(browser, width);
      await openSettled(page, `/s/${unicodeSlug}`);
      await expectExactTexts(page, [texts.title], `the story page at ${width} px`);
      await openSettled(page, `/s/${unicodeSlug}/${unicodeChapter}`);
      await expectExactTexts(
        page,
        [texts.chapterTitle, texts.body, texts.comment],
        `the reader at ${width} px`,
      );
      await openSettled(page, `/u/${longHandle}`);
      await expectExactTexts(page, [texts.bio], `the profile at ${width} px`);
      await page.context().close();
    }
  });
});
