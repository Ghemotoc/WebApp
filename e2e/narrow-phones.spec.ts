/**
 * The smallest phones, in a real browser (story S1-E4-17).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, in ten languages:
 * - a member's Inbox, its number and the account button stand on one line from 320 px;
 * - no two words of the bottom bar touch, and none reaches the edge of the bar, on any phone;
 * - the visitor's like button grows with its words, which keep 10 px above and under them, and the
 *   number of likes stays on one line;
 * - Share has the height and the corners of the buttons beside it.
 * Test data: adult_writer's interface language, put back to English afterwards; a classic of
 * one chapter, with adult_writer as a stand-in for the classics account, removed afterwards.
 */
import type { Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

const languages = ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
const writerId = '00000000-0000-4000-8000-000000000001';
/** teacher, whose like puts a number beside the heart (no number shows at zero, S1-E20-02). */
const readerId = '00000000-0000-4000-8000-000000000007';
const slug = 'narrow-phones-e2e';
const authorName = 'Testa Ingusta';

/** Gives the test member an interface language. */
function setMemberLanguage(language: string) {
  runSql(`update public.profiles set locale = '${language}' where id = '${writerId}';`);
}

/** Removes this spec's story and its author. */
function cleanUp() {
  runSql(`delete from public.stories where slug = '${slug}';
    delete from public.classic_authors where name = '${authorName}';`);
}

/** A classic of one short chapter with one like, because a visitor reads a classic to its end. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, died_year) values ('${authorName}', 1890);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
    values ('${writerId}', '${slug}', 'The small phone', 'x', 'en',
      (select id from public.categories where slug = 'poetry'), 'completed', 'all_ages',
      now() - interval '1 day', now() - interval '1 day',
      (select id from public.classic_authors where name = '${authorName}'));
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'narrow01', 1, 'One', 'x', 2, 'published', 'One', 'Ring ring.', 2,
      first_published_at
    from public.stories where slug = '${slug}';
    insert into public.chapter_likes (user_id, chapter_id)
    select '${readerId}', id from public.chapters where code = 'narrow01';`);
}

/** The space between each two words of the bottom bar and at its two ends, and the tops of the header's two buttons. */
function measureShell(page: Page) {
  return page.evaluate(() => {
    const boxes = (selector: string) =>
      [...document.querySelectorAll(selector)].map((element) => element.getBoundingClientRect());
    const words = boxes('nav.fixed li a > span:first-of-type');
    const [bar] = boxes('nav.fixed ul');
    const tools = boxes('header.site-bar [role="group"] :is(a, button)').filter(
      (box) => box.width > 0,
    );
    return {
      gaps: words.slice(1).map((word, index) => word.left - (words[index]?.right ?? 0)),
      edges: [
        (words.at(0)?.left ?? 0) - (bar?.left ?? 0),
        (bar?.right ?? 0) - (words.at(-1)?.right ?? 0),
      ],
      toolTops: new Set(tools.map((box) => Math.round(box.top))).size,
      pushed: document.documentElement.scrollWidth - window.innerWidth,
    };
  });
}

/** The space around the words of the visitor's like button, and how many lines the number takes. */
function measureLikeButton(page: Page) {
  return page
    .locator('a[href="/sign-in"]:has(> span)')
    .last()
    .evaluate((button) => {
      const words = document.createRange();
      words.selectNodeContents(button);
      const inner = words.getBoundingClientRect();
      const outer = button.getBoundingClientRect();
      return {
        above: inner.top - outer.top,
        below: outer.bottom - inner.bottom,
        numberLines: button.querySelector('span')?.getClientRects().length,
        pushed: document.documentElement.scrollWidth - window.innerWidth,
      };
    });
}

test.beforeAll(() => {
  openReleasedLanguages();
  seedStory();
});
test.afterAll(() => {
  setMemberLanguage('en');
  cleanUp();
  closeReleasedLanguages();
});

test('the header and the bottom bar of a member have room in every language', async ({
  page,
  context,
}) => {
  test.setTimeout(90_000);
  const { session } = await signInPersona('adult_writer');
  await useSessionInBrowser(context, session);
  await page.setViewportSize({ width: 320, height: 700 });
  for (const language of languages) {
    setMemberLanguage(language);
    // Together is the last word of the bar, and the open page's word is bold, so it is the widest.
    await page.goto('/forums');
    await expect(page.locator('html')).toHaveAttribute('lang', language);
    await expect(page.locator('nav.fixed li')).toHaveCount(4);
    for (const width of [320, 340, 360, 390, 400, 412, 430]) {
      await page.setViewportSize({ width, height: 700 });
      const shell = await measureShell(page);
      const where = `${language} at ${String(width)} px`;
      expect(Math.min(...shell.gaps), `words touch, ${where}`).toBeGreaterThanOrEqual(4);
      expect(Math.min(...shell.edges), `a word at the edge, ${where}`).toBeGreaterThanOrEqual(6);
      expect(shell.toolTops, `Inbox and account on one line, ${where}`).toBe(1);
      expect(shell.pushed, `nothing pushes the page, ${where}`).toBeLessThanOrEqual(0);
    }
  }
});

test('the like button of a visitor grows with its words in every language', async ({ page }) => {
  test.setTimeout(90_000);
  await page.setViewportSize({ width: 320, height: 780 });
  for (const language of languages) {
    await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
      LANGUAGE_STORAGE_KEY,
      language,
    ] as const);
    await page.goto(`/s/${slug}/narrow01`);
    await expect(page.locator('html')).toHaveAttribute('lang', language);
    await expect(page.locator('a[href="/sign-in"]:has(> span)').last()).toBeVisible();
    for (const width of [320, 360]) {
      await page.setViewportSize({ width, height: 780 });
      const button = await measureLikeButton(page);
      const where = `${language} at ${String(width)} px`;
      expect(Math.min(button.above, button.below), `room, ${where}`).toBeGreaterThanOrEqual(9.5);
      expect(button.numberLines, `the number on one line, ${where}`).toBe(1);
      expect(button.pushed, `nothing pushes the page, ${where}`).toBeLessThanOrEqual(0);
    }
  }
});

test('Share stands beside the other buttons with their height and corners', async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 780 });
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(`/s/${slug}/narrow01`);
  const share = page.getByRole('button', { name: /^Share/ }).last();
  await share.scrollIntoViewIfNeeded();
  await expect(share).toHaveCSS('border-radius', '12px');
  await expect(share).toHaveCSS('height', '44px');
});
