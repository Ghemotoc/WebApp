/**
 * The chapter reader in a real browser (story S1-E4-01a; board 3.5).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - from the story page a reader opens a chapter: "Chapter 1" (no "of 2" while no chapter is marked
 *   last, CALM-6) over the title as the H1 with no byline (board B02, NEWLOOK-5b), the text as
 *   real HTML paragraphs in the story's language;
 *   "Next: chapter 2" at the chapter's end, the chapter navigation's "‹ Chapter 1" (named for its
 *   chapter) and the chapter bar's Back move between chapters and back to the story (CALM-5); a
 *   draft between them is skipped; the last chapter ends with "That's the latest chapter so far.";
 * - Contents in the chapter bar lists the published chapters with this one marked, takes turns
 *   with Aa and gives focus back on Escape (user story 2.2, board B02);
 * - one read is counted per chapter per tab (a reload doesn't add one), never the writer's own;
 * - a signed-out visitor gets the teaser page instead of the reader (S1-E4-04; the teaser itself
 *   is tested in teaser.spec.ts);
 * - kid_14_ok gets "This chapter isn't available" for a 16+ story; so does a draft's address;
 * - the chapters' words (V85, Robert, 12 Dec 2026; boards B01, B04 and B05): Words after Chapters
 *   in the story page's numbers, each published chapter's words under its title, the open
 *   chapter's in the reader's bar and the next chapter's in the line over the end row, written
 *   the language's way ("2,140 words", "2.140 de cuvinte");
 * - no doodles on the reader; axe in all 12 views (390, 768 and 1440 px, light and night,
 *   Romanian and English) finds nothing serious; nothing scrolls sideways, down to 320 px.
 * Test data: chapters made in SQL on adult_writer's seed story "Stația meteo"; removed after.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Locator, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';

/** The personas' user IDs (supabase/seed.sql). Used only in SQL, never on screen. */
const personaIds: Partial<Record<SignInPersonaName, string>> = {
  adult_writer: '00000000-0000-4000-8000-000000000001',
  kid_14_ok: '00000000-0000-4000-8000-000000000003',
  teacher: '00000000-0000-4000-8000-000000000007',
};

/** Removes this spec's chapters and read totals, and puts the story and languages back. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`update public.stories set rating = 'all_ages' where id = '${storyId}';`);
  const ids = Object.values(personaIds).map((id) => `'${id}'`);
  runSql(`update public.profiles set locale = 'ro' where id in (${ids.join(', ')});`);
}

/** Two published chapters with a draft between them. */
function seedChapters() {
  cleanUp();
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    values
      ('${storyId}', '${personaIds.adult_writer}', 'readera1', 1, 'Caietele bunicii', 'x', 450,
        'published', 'Caietele bunicii',
        'Bunica mea **notează** vremea în fiecare dimineață.' || chr(10) || chr(10) || 'Apoi ascultă radioul.',
        450, '2026-10-09T09:00:00Z'),
      ('${storyId}', '${personaIds.adult_writer}', 'readerb2', 2, 'Ciornă', 'x', 1,
        'draft', null, null, null, null),
      ('${storyId}', '${personaIds.adult_writer}', 'readerc3', 3, 'Vântul de miercuri', 'x', 3,
        'published', 'Vântul de miercuri', 'Vântul se întoarce.', 3, '2026-10-10T09:00:00Z');`);
}

/** Today's read total for a chapter (Romania date). */
function readsToday(code: string): string {
  return runSql(`select coalesce((select total from public.chapter_reads
      join public.chapters on chapters.id = chapter_reads.chapter_id
      where chapters.code = '${code}' and read_on = (now() at time zone 'Europe/Bucharest')::date), 0)`);
}

/** Opens a page as a persona, in a fresh browser context, in English unless a test asks. */
async function openAsPersona(
  browser: Browser,
  persona: SignInPersonaName,
  path: string,
  language: 'en' | 'ro' = 'en',
) {
  runSql(
    `update public.profiles set locale = '${language}' where id = '${personaIds[persona] ?? ''}';`,
  );
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** The chapter navigation under the paper (CALM-5): Previous, the dots and Next. */
function chapterNav(page: Page) {
  return page.getByRole('navigation', { name: 'Chapter navigation' });
}

/**
 * Where an element is drawn; fails the test when it has no box (not on the page).
 *
 * @param locator - the element
 * @returns its box
 */
async function boxOf(locator: Locator) {
  const box = await locator.boundingBox();
  if (box === null) throw new Error('the element has no box');
  return box;
}

/** The chapter bar over the chapter (CALM-5). */
function chapterBar(page: Page) {
  return page.getByTestId('chapter-bar');
}

test.describe('chapter reader (S1-E4-01a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedChapters);
  test.afterAll(cleanUp);

  test('a reader opens a chapter from the story page and moves between chapters', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}`);
    await page.getByRole('link', { name: 'Caietele bunicii' }).click();
    await expect(page).toHaveURL(`/s/${slug}/readera1`);

    // The header (board B02, NEWLOOK-5b): the place over the title as H1, and no byline: the
    // minutes are in the reader's bar and the writer in About this story at the chapter's end.
    await expect(page.locator('header').getByText('Chapter 1', { exact: true })).toBeVisible();
    await expect(page.getByRole('heading', { level: 1, name: 'Caietele bunicii' })).toBeVisible();
    await expect(page.getByText('by Lia Scrie · 9 Oct 2026 · 3 min read')).toHaveCount(0);

    // The text is real HTML, in the story's language.
    const text = page.locator('.tmc-chapter-text');
    await expect(text).toHaveAttribute('lang', 'ro');
    await expect(text.locator('p')).toHaveCount(2);
    await expect(text.locator('strong')).toHaveText('notează');
    await expectNoDoodles(page);

    // Next skips the draft; the first chapter has no previous one, so the navigation holds only
    // "Chapter 2 ›" (board B05, NEWLOOK-5b).
    await expect(chapterNav(page).getByRole('link')).toHaveCount(1);
    await page.getByRole('link', { name: 'Next: chapter 2' }).click();
    await expect(page).toHaveURL(`/s/${slug}/readerc3`);
    await expect(page.locator('header').getByText('Chapter 2', { exact: true })).toBeVisible();
    // WIDE-6: no "End of chapter" line, only the row of Like, Comment and the way on.
    await expect(page.getByText(/^End of chapter/)).toHaveCount(0);
    await expect(page.getByText('That’s the latest chapter so far.')).toBeVisible();
    // The latest chapter so far: the navigation's right side says "Latest" (board B02).
    await expect(chapterNav(page).getByText('Latest', { exact: true })).toBeVisible();
    await expect(chapterNav(page).getByRole('link')).toHaveCount(1);
    await expect(chapterBar(page).getByRole('link', { name: /^Next chapter/ })).toHaveCount(0);

    // Previous, named for its chapter, and the bar's Back to the story.
    await chapterNav(page).getByRole('link', { name: 'Chapter 1: Caietele bunicii' }).click();
    await expect(page).toHaveURL(`/s/${slug}/readera1`);
    await chapterBar(page)
      .getByRole('link', { name: /^Back to / })
      .click();
    await expect(page).toHaveURL(`/s/${slug}`);
  });

  test('the chapter ends with one row: Like and Chapter comments on the left, Next on the right (WIDE-6, B02)', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/readera1`);
    const comment = page.getByRole('button', { name: /^Chapter comments/ });
    const next = page.getByRole('link', { name: 'Next: chapter 2' });
    // Wide: one row, Chapter comments on the left of Next and level with it.
    await page.setViewportSize({ width: 1440, height: 900 });
    await next.scrollIntoViewIfNeeded();
    const commentBox = await boxOf(comment);
    const nextBox = await boxOf(next);
    expect(Math.abs(commentBox.y - nextBox.y)).toBeLessThan(4);
    expect(nextBox.x).toBeGreaterThan(commentBox.x);
    // Narrow: Next wraps to its own line below.
    await page.setViewportSize({ width: 390, height: 844 });
    await next.scrollIntoViewIfNeeded();
    const narrowComment = await boxOf(comment);
    const narrowNext = await boxOf(next);
    expect(narrowNext.y).toBeGreaterThan(narrowComment.y + 20);
    await page.context().close();
  });

  test('About this story closes every chapter: the story, the writer and Follow (WIDE-4)', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/readera1`);
    await page.setViewportSize({ width: 1440, height: 900 });
    await chapterNav(page).scrollIntoViewIfNeeded();
    const about = page.getByTestId('chapter-end-about');
    await expect(about.getByRole('heading', { name: 'About this story' })).toBeVisible();
    // The story's part: the title and "Story page" open the story, then the facts.
    await expect(about.getByRole('link', { name: 'Stația meteo' })).toHaveAttribute(
      'href',
      `/s/${slug}`,
    );
    await expect(about.getByRole('link', { name: 'Story page' })).toHaveAttribute(
      'href',
      `/s/${slug}`,
    );
    await expect(about.getByText(/2 chapters · .* words · Ongoing/)).toBeVisible();
    // The writer's part: the pen name opens the profile, and a reader can follow.
    await expect(about.getByRole('link', { name: 'Lia Scrie' })).toHaveAttribute('href', /^\/u\//);
    await expect(about.getByRole('button', { name: /Follow/ })).toBeVisible();
    // It sits after the chapter navigation and before the comments.
    const navBox = await boxOf(chapterNav(page));
    const aboutBox = await boxOf(about);
    const commentsBox = await boxOf(page.locator('#comments-heading'));
    expect(aboutBox.y).toBeGreaterThan(navBox.y);
    expect(commentsBox.y).toBeGreaterThan(aboutBox.y);
    // Under 600 px the writer's part stacks below the story's.
    await page.setViewportSize({ width: 390, height: 844 });
    await about.scrollIntoViewIfNeeded();
    const storyLink = await boxOf(about.getByRole('link', { name: 'Story page' }));
    const writerLink = await boxOf(about.getByRole('link', { name: 'Lia Scrie' }));
    expect(writerLink.y).toBeGreaterThan(storyLink.y);
    const serious = (
      await new AxeBuilder({ page }).include('[data-testid="chapter-end-about"]').analyze()
    ).violations.filter((violation) => ['serious', 'critical'].includes(violation.impact ?? ''));
    expect(serious).toEqual([]);
    await page.context().close();
  });

  test('the chapter words show on the story page, in the bar and at the end (V85)', async ({
    browser,
  }) => {
    // The first chapter's published text counts 2,140 words; the second, 3 (seedChapters).
    runSql(`update public.chapters set published_word_count = 2140 where code = 'readera1';`);
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}`);
    // Board B01: Words after Chapters, the published chapters' words added up.
    const numbers = page.getByRole('group', { name: 'Story numbers' });
    await expect(numbers.getByText('Words', { exact: true })).toBeVisible();
    await expect(numbers.getByText('2,143', { exact: true })).toBeVisible();
    // Board B01: each chapter row shows its words under the title, in the muted meta type.
    const firstWords = page.locator('[data-chapter-words]').first();
    await expect(firstWords).toHaveText('2,140 words');
    await expect(firstWords).toHaveCSS('font-size', '13px');
    await expect(page.locator('[data-chapter-words]').nth(1)).toHaveText('3 words');
    // Board B04: the reader's bar says the chapter's words after its place.
    await page.getByRole('link', { name: 'Caietele bunicii' }).click();
    await expect(page.getByTestId('chapter-bar-meta')).toContainText('Chapter 1 · 2,140 words');
    // Board B05: the line over the end row adds the next chapter's words before its minutes.
    await expect(page.getByText(/3 words · 1 min$/)).toBeVisible();
    await page.context().close();
    // In Romanian the number takes a point between thousands and the plural "de cuvinte".
    const romanian = await openAsPersona(browser, 'teacher', `/s/${slug}/readera1`, 'ro');
    await expect(romanian.getByTestId('chapter-bar-meta')).toContainText('2.140 de cuvinte');
    await romanian.context().close();
  });

  test('Contents in the chapter bar lists the chapters, marks this one and closes like Aa', async ({
    browser,
  }) => {
    // User story 2.2, board B02: "Contents in the bar (the chapter list in a panel, the current
    // chapter marked)", one panel open at a time, Escape gives focus back.
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/readerc3`);
    const contents = chapterBar(page).getByRole('button', { name: 'Contents' });
    await expect(contents).toHaveAttribute('aria-expanded', 'false');
    await contents.click();
    const panel = page.getByRole('region', { name: 'Contents' });
    await expect(panel).toBeVisible();
    await expect(contents).toHaveAttribute('aria-expanded', 'true');
    // The two published chapters, not the draft between them; this one is marked in words.
    await expect(panel.getByRole('link')).toHaveCount(2);
    // The number has its own column (board B22), so the link is named by the title.
    const current = panel.getByRole('link', { name: /Vântul de miercuri/ });
    await expect(current).toHaveAttribute('aria-current', 'page');
    await expect(current).toContainText('You are here');
    // Aa takes its place: one panel at a time.
    await chapterBar(page).getByRole('button', { name: 'Reading settings' }).click();
    await expect(panel).toHaveCount(0);
    await chapterBar(page).getByRole('button', { name: 'Reading settings' }).click();
    // Escape closes Contents and gives focus back to it.
    await contents.click();
    await expect(panel).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(panel).toHaveCount(0);
    await expect(contents).toBeFocused();
    // A chapter in the list opens it.
    await contents.click();
    // Named by the title alone, as above (board B22).
    await panel.getByRole('link', { name: /Caietele bunicii/ }).click();
    await expect(page).toHaveURL(`/s/${slug}/readera1`);
    await page.context().close();
  });

  test('a read is counted once per chapter per tab, never the writer’s own', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/readera1`);
    await expect(page.locator('.tmc-chapter-text')).toBeVisible();
    await expect.poll(() => readsToday('readera1')).toBe('1');
    await page.reload();
    await expect(page.locator('.tmc-chapter-text')).toBeVisible();
    // Give a second call the time it would need, then check nothing was added.
    await page.waitForTimeout(500);
    expect(readsToday('readera1')).toBe('1');

    const writer = await openAsPersona(browser, 'adult_writer', `/s/${slug}/readera1`);
    await expect(writer.locator('.tmc-chapter-text')).toBeVisible();
    await writer.waitForTimeout(500);
    expect(readsToday('readera1')).toBe('1');
  });

  test('a signed-out visitor gets the teaser page, not the reader', async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto(`/s/${slug}/readera1`);
    await expect(page.getByRole('heading', { level: 2, name: 'Caietele bunicii' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Log in to read on' })).toBeVisible();
    // No chapter bar or chapter navigation for a visitor.
    await expect(page.getByTestId('chapter-bar')).toHaveCount(0);
    await expect(page.getByRole('navigation', { name: 'Chapter navigation' })).toHaveCount(0);
  });

  test('a draft, and a 16+ story for kid_14_ok, are not available', async ({ browser }) => {
    const reader = await openAsPersona(browser, 'teacher', `/s/${slug}/readerb2`);
    await expect(
      reader.getByRole('heading', { name: 'This chapter isn’t available' }),
    ).toBeVisible();

    runSql(`update public.stories set rating = '16_plus' where id = '${storyId}';`);
    const kid = await openAsPersona(browser, 'kid_14_ok', `/s/${slug}/readera1`);
    await expect(kid.getByRole('heading', { name: 'This chapter isn’t available' })).toBeVisible();
    await expect(kid.getByText('notează')).toHaveCount(0);
  });

  test('every view passes axe and fits, down to 320 px', async ({ browser }) => {
    test.setTimeout(240_000);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    for (const view of everyView([`/s/${slug}/readera1`])) {
      runSql(
        `update public.profiles set locale = '${view.language}' where id = '${personaIds.teacher}';`,
      );
      const page = await context.newPage();
      await test.step(`axe at ${view.width} px, ${view.theme}, ${view.language}`, async () => {
        await checkScreen(page, view);
        await expect(page.locator('.tmc-chapter-text')).toBeVisible();
      });
      await page.close();
    }
    // The narrowest phone (WCAG 1.4.10): nothing scrolls sideways.
    const narrow = await context.newPage();
    await narrow.setViewportSize({ width: 320, height: 800 });
    await narrow.goto(`/s/${slug}/readerc3`);
    await expect(narrow.locator('.tmc-chapter-text')).toBeVisible();
    expect(await narrow.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      320,
    );
  });
});
