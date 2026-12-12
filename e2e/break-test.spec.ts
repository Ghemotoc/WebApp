/**
 * The break test of the new look: the pages hold up when people and networks do odd things
 * (NEWLOOK-QA; Robert's size and fit rules, 11 Dec 2026; CLAUDE.md rule 21 and the DoD's
 * accessibility list).
 *
 * What it proves, each test on its own with its own data:
 * - a title, a bio and a comment made of one very long unbroken word wrap inside the window at
 *   320 and 390 px instead of pushing the page sideways;
 * - a member with no stories, an empty Library and no notifications gets real empty pages: a
 *   heading, words that say what to do, no loading shapes left behind, nothing sideways or
 *   overlapping;
 * - on a slow network a story page shows its loading shapes, never a broken half page, and then
 *   the story;
 * - pressing a main button twice in a row (a double click on Post comment) does the thing once;
 * - by keyboard alone a person moves through the top bar with a visible focus ring, opens the
 *   Report dialog, stays inside it while tabbing and is put back on the button by Escape;
 * - reloading in the middle of starting a story brings the page back without an error and without
 *   making a story;
 * - the browser's Back button after a search goes back to the search page, whole;
 * - no main page throws an error the page doesn't catch (pageerror).
 * People: the long writer and an empty member, throwaway accounts from e2e/support/longContent.ts,
 * so no seed persona changes; the dialog's profile is the adult_writer persona's, only read.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import {
  ensureTestMember,
  longChapterCodes,
  longHandle,
  longStorySlug,
  longWriterEmail,
  removeLongContent,
  seedLongContent,
  setLongWriterLanguage,
  signInTestMember,
  titleLimitInDatabase,
} from './support/longContent';
import { startNewStory } from './support/newStoryWizard';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';

/** A member with nothing yet: no stories, no library, no notifications. */
const emptyMemberEmail = 'empty-member-break-test@example.com';
const emptyMemberHandle = 'emptymemberbreaktest';

/** The long writer's user ID, as SQL. */
const writerIdSql = `(select id from auth.users where email = '${longWriterEmail}')`;

/** The story this spec's long-word test makes, and its chapter. */
const longWordSlug = 'break-test-long-word';
const longWordChapter = 'breakwd1';

/**
 * One unbroken word of the length asked for, in ordinary letters.
 *
 * @param length - how many letters
 * @returns the word
 */
function unbrokenWord(length: number): string {
  return 'Pneumonoultramicroscopicsilicovolcanoconiosis'.repeat(10).slice(0, length);
}

/**
 * Opens a fresh browser context signed in as a throwaway member, in English, by day.
 *
 * @param browser - the test's browser
 * @param email - the member's address
 * @param width - the window width
 * @returns a page, not yet on any address
 */
async function openAs(browser: Browser, email: string, width: number): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await signInTestMember(context, email);
  await context.addInitScript(
    ([languageKey, themeKey]) => {
      localStorage.setItem(languageKey, 'en');
      localStorage.setItem(themeKey, 'light');
    },
    [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY] as const,
  );
  const page = await context.newPage();
  await page.emulateMedia({ reducedMotion: 'reduce' });
  return page;
}

/**
 * Opens an address and waits until its data is in and its loading shapes are gone.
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
 * Fails when the page is wider than the window, naming what pushes it out.
 *
 * @param page - the page, settled
 * @param where - what the message calls the view
 */
async function expectNoSidewaysScroll(page: Page, where: string): Promise<void> {
  const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
  const windowWidth = page.viewportSize()?.width ?? 0;
  const culprits = pageWidth > windowWidth ? await elementsPastTheEdge(page) : '';
  expect(pageWidth, `${where} scrolls sideways: ${culprits}`).toBeLessThanOrEqual(windowWidth);
}

/**
 * Fails when the element holding some text reaches past the window's right edge.
 *
 * @param page - the page
 * @param text - the start of the text
 * @param where - what the message calls it
 */
async function expectTextInsideWindow(page: Page, text: string, where: string): Promise<void> {
  const element = page.getByText(text, { exact: false }).first();
  await element.scrollIntoViewIfNeeded();
  await expect(element).toBeVisible();
  const box = await element.boundingBox();
  const windowWidth = page.viewportSize()?.width ?? 0;
  expect((box?.x ?? 0) + (box?.width ?? 0), `${where} runs past the window`).toBeLessThanOrEqual(
    windowWidth + 1,
  );
}

/** Makes the long-word story: a title, a chapter and a comment that are one unbroken word. */
function seedLongWords(titleWord: string, commentWord: string): void {
  runSql(`delete from public.comments where chapter_id in (select id from public.chapters
      where code = '${longWordChapter}');
    delete from public.chapters where code = '${longWordChapter}';
    delete from public.stories where slug = '${longWordSlug}';
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values (${writerIdSql}, '${longWordSlug}', 'A ${titleWord}', 'One word.', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, '${longWordChapter}', 1, 'One', 'x', 3, 'published', 'One',
      'Three short words.', 3, now() from public.stories where slug = '${longWordSlug}';
    insert into public.comments (user_id, chapter_id, body)
    select ${writerIdSql}, id, '${commentWord}' from public.chapters where code = '${longWordChapter}';`);
}

/** Removes the long-word story and puts the long writer's bio back to empty. */
function removeLongWords(): void {
  runSql(`delete from public.comments where chapter_id in (select id from public.chapters
      where code = '${longWordChapter}');
    delete from public.chapters where code = '${longWordChapter}';
    delete from public.stories where slug = '${longWordSlug}';
    update public.profiles set bio = '' where id = ${writerIdSql};`);
}

/**
 * Describes the element that has the focus now: its name, whether it shows a focus ring
 * (an outline or a ring drawn as a box shadow) and whether it can be seen.
 *
 * @param page - the page
 * @returns the focused element's description and whether it shows a ring
 */
async function focusedElement(page: Page) {
  return page.evaluate(() => {
    const element = document.activeElement;
    if (element === null || element === document.body) {
      return { name: 'body', hasRing: true, isVisible: true };
    }
    const style = getComputedStyle(element);
    const hasOutline = style.outlineStyle !== 'none' && parseFloat(style.outlineWidth) > 0;
    const box = element.getBoundingClientRect();
    return {
      name: `${element.tagName.toLowerCase()} "${(element.getAttribute('aria-label') ?? element.textContent ?? '').trim().slice(0, 40)}"`,
      hasRing: hasOutline || style.boxShadow !== 'none',
      isVisible: box.width > 0 && box.height > 0,
    };
  });
}

test.describe('the break test of the new look (NEWLOOK-QA)', () => {
  test.beforeAll(() => {
    seedLongContent();
    setLongWriterLanguage('en');
    ensureTestMember(emptyMemberEmail, emptyMemberHandle);
  });
  test.afterAll(removeLongContent);

  test('one very long unbroken word in a title, a bio and a comment wraps inside the window', async ({
    browser,
  }) => {
    test.setTimeout(120_000);
    // Step 1: a title as long as the database takes, a 300-letter bio and a 400-letter comment,
    // each one word with no space to break at.
    // Each word starts with its own name, so the first 30 letters find that text and not
    // another one (all three would otherwise share the same opening letters).
    const titleWord = 'Title' + unbrokenWord(titleLimitInDatabase('stories_title_length') - 7);
    const bioWord = 'Bio' + unbrokenWord(297);
    const commentWord = 'Comment' + unbrokenWord(393);
    seedLongWords(titleWord, commentWord);
    runSql(`update public.profiles set bio = '${bioWord}' where id = ${writerIdSql};`);
    try {
      for (const width of [320, 390]) {
        const page = await openAs(browser, longWriterEmail, width);
        // Step 2: the story page and the reader with its comment, then the profile.
        await openSettled(page, `/s/${longWordSlug}`);
        await expectNoSidewaysScroll(page, `the story page at ${width} px`);
        await expectTextInsideWindow(page, titleWord.slice(0, 30), `the title at ${width} px`);
        await openSettled(page, `/s/${longWordSlug}/${longWordChapter}`);
        await expectTextInsideWindow(page, commentWord.slice(0, 30), `the comment at ${width} px`);
        await expectNoSidewaysScroll(page, `the reader at ${width} px`);
        await openSettled(page, `/u/${longHandle}`);
        await expectTextInsideWindow(page, bioWord.slice(0, 30), `the bio at ${width} px`);
        await expectNoSidewaysScroll(page, `the profile at ${width} px`);
        await page.context().close();
      }
    } finally {
      removeLongWords();
    }
  });

  test('a member with nothing yet gets whole empty pages for Write, the Library and notifications', async ({
    browser,
  }) => {
    test.setTimeout(120_000);
    for (const width of [320, 1440]) {
      const page = await openAs(browser, emptyMemberEmail, width);
      for (const address of ['/write', '/library', '/notifications']) {
        const where = `${address} at ${width} px`;
        await openSettled(page, address);
        // A heading, and words beyond it that say what the page is for or what to do next.
        const heading = page.getByRole('heading', { level: 1 }).first();
        await expect(heading, `${where} has no heading`).toBeVisible();
        const headingText = (await heading.innerText()).trim();
        const mainText = (await page.locator('main').innerText()).trim();
        expect(mainText.length, `${where} shows only its heading`).toBeGreaterThan(
          headingText.length + 10,
        );
        await expectNoSidewaysScroll(page, where);
        expect(await findOverlaps(page), `overlaps on ${where}`).toEqual([]);
      }
      await page.context().close();
    }
  });

  test('on a slow network the story page shows its loading shapes, then the story', async ({
    browser,
  }) => {
    test.setTimeout(90_000);
    for (const width of [390, 1440]) {
      const page = await openAs(browser, longWriterEmail, width);
      // Every database read waits two seconds, the way a weak phone signal feels.
      await page.route('**/rest/v1/**', async (route) => {
        await new Promise((resolve) => setTimeout(resolve, 2_000));
        await route.continue().catch(() => undefined);
      });
      await page.goto(`/s/${longStorySlug}`);
      // While it waits: the shapes, in a page that keeps its width and overlaps nothing.
      await expect(page.getByTestId('page-placeholder').first()).toBeVisible({ timeout: 5_000 });
      await expectNoSidewaysScroll(page, `the loading story page at ${width} px`);
      expect(await findOverlaps(page), `overlaps while loading at ${width} px`).toEqual([]);
      // Then the story itself, and no shapes left behind.
      await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible({
        timeout: 30_000,
      });
      await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 30_000 });
      await expectNoSidewaysScroll(page, `the loaded story page at ${width} px`);
      await page.context().close();
    }
  });

  test('a double click on Post comment posts the comment once', async ({ browser }) => {
    const chapterIdSql = `(select id from public.chapters where code = '${longChapterCodes[1]}')`;
    const countComments = () =>
      runSql(`select count(*) from public.comments where chapter_id = ${chapterIdSql}
        and user_id = ${writerIdSql} and deleted_at is null;`);
    runSql(`delete from public.comments where chapter_id = ${chapterIdSql};`);
    try {
      const page = await openAs(browser, longWriterEmail, 1440);
      await openSettled(page, `/s/${longStorySlug}/${longChapterCodes[1]}`);
      await page.getByLabel('Add a comment').fill('The harbour scene stayed with me all day.');
      await page.getByRole('button', { name: 'Post comment' }).dblclick();
      // The first press saves it; the second must not save it again.
      await expect.poll(countComments, { timeout: 10_000 }).toBe('1');
      await page.waitForTimeout(2_000);
      expect(countComments(), 'comments saved by one double click').toBe('1');
      await page.context().close();
    } finally {
      runSql(`delete from public.comments where chapter_id = ${chapterIdSql};`);
    }
  });

  test('by keyboard alone a person moves through the top bar and in and out of a dialog', async ({
    browser,
  }) => {
    test.setTimeout(90_000);
    const page = await openAs(browser, longWriterEmail, 1440);
    await openSettled(page, '/u/adult_writer');
    const topBar = page.getByRole('navigation', { name: 'Main' }).first();
    const reportButton = page.getByRole('button', { name: 'Report @adult_writer' });

    // Step 1: Tab from the top of the page until the focus is on the Report button. On the way it
    // must pass through the top bar's links, and every stop must be visible with a focus ring.
    let passedTopBar = false;
    for (let press = 0; press < 80; press += 1) {
      await page.keyboard.press('Tab');
      const focused = await focusedElement(page);
      expect(focused.isVisible, `${focused.name} has the focus but can't be seen`).toBe(true);
      expect(focused.hasRing, `${focused.name} has the focus but no focus ring`).toBe(true);
      if (await topBar.evaluate((bar) => bar.contains(document.activeElement))) passedTopBar = true;
      if (await reportButton.evaluate((button) => button === document.activeElement)) break;
    }
    expect(passedTopBar, 'the focus never reached the top bar').toBe(true);
    await expect(reportButton).toBeFocused();

    // Step 2: Enter opens the dialog with the focus inside it.
    await page.keyboard.press('Enter');
    const dialog = page.getByRole('dialog', { name: 'Report this profile' });
    await expect(dialog).toBeVisible();
    await expect
      .poll(() => dialog.evaluate((box) => box.contains(document.activeElement)))
      .toBe(true);

    // Step 3: tabbing never leaves the dialog for the page behind it.
    for (let press = 0; press < 20; press += 1) {
      await page.keyboard.press('Tab');
      const outside = await dialog.evaluate(
        (box) =>
          document.activeElement !== null &&
          document.activeElement !== document.body &&
          !box.contains(document.activeElement),
      );
      expect(outside, 'Tab left the open dialog').toBe(false);
    }

    // Step 4: Escape closes it and puts the focus back on the Report button.
    await page.keyboard.press('Escape');
    await expect(dialog).toBeHidden();
    await expect(reportButton).toBeFocused();
    await page.context().close();
  });

  test('reloading in the middle of starting a story brings the page back without an error', async ({
    browser,
  }) => {
    const title = 'Reloaded before it was made';
    const page = await openAs(browser, longWriterEmail, 1440);
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(error.message));
    await openSettled(page, '/write/new');
    await startNewStory(page, { title });
    // Reload before the last step's Create button is pressed.
    await page.reload();
    await expect(page.locator('main')).toBeVisible();
    await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
    await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 15_000 });
    await expectNoSidewaysScroll(page, 'the new story page after a reload');
    expect(pageErrors, 'errors the page threw').toEqual([]);
    const made = runSql(`select count(*) from public.stories where title = '${title}';`);
    expect(made, 'a story made by a reload').toBe('0');
    await page.context().close();
  });

  test('the Back button after a search goes back to a whole search page', async ({ browser }) => {
    const page = await openAs(browser, longWriterEmail, 390);
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(error.message));
    await openSettled(page, '/search');
    const field = page.getByRole('main').getByLabel('Search stories, writers and Together');
    await field.fill('Lighthouse');
    await field.press('Enter');
    await expect(page).toHaveURL(/[?&]q=Lighthouse/);
    await page.waitForLoadState('networkidle');
    // Back: the search page without the term, with its field and nothing broken.
    await page.goBack();
    await expect(page).not.toHaveURL(/[?&]q=/);
    await expect(
      page.getByRole('main').getByLabel('Search stories, writers and Together'),
    ).toBeVisible();
    await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 15_000 });
    await expectNoSidewaysScroll(page, 'the search page after Back');
    expect(pageErrors, 'errors the page threw').toEqual([]);
    await page.context().close();
  });

  test('no main page throws an error it does not catch', async ({ browser }) => {
    test.setTimeout(120_000);
    const page = await openAs(browser, longWriterEmail, 1440);
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(`${page.url()}: ${error.message}`));
    const addresses = [
      '/',
      '/discover',
      '/search?q=Lighthouse',
      `/s/${longStorySlug}`,
      `/s/${longStorySlug}/${longChapterCodes[0]}`,
      '/library',
      '/write',
      '/write/new',
      `/u/${longHandle}`,
      '/notifications',
      '/settings',
    ];
    for (const address of addresses) await openSettled(page, address);
    expect(pageErrors, 'errors the pages threw').toEqual([]);
    await page.context().close();
  });
});
