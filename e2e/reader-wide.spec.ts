/**
 * The wide reader's side panel, in a real browser (bundle WIDE-1; board B18-ReaderWide, approved
 * by Robert, 27 Nov 2026, 17:47 UTC).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - at 1440 px the bar has a "Hide the side panel" toggle beside Aa, pressed while it is hidden;
 * - pressing it hides the side column: the paper sits in the middle of the window, Aa opens
 *   Reading settings as a small panel under the bar (with a Side panel row at its top), and About
 *   this story follows the comments;
 * - the choice is kept on the account: a fresh browser opens the chapter with the panel hidden,
 *   and Show in Reading settings brings the side column back;
 * - at 1100 px there is no side column, so there is no Side panel button and no Side panel row
 *   (the break test);
 * - the hidden reader passes axe and the no-doodles guard;
 * - WIDE-2: once AdSense is live, two thin 160 × 600 rails sit beside the paper with the side
 *   panel hidden (never with it shown), never over the text, and stay in view as the reader
 *   scrolls; at 1100 px only the right one shows, and at 900 px none.
 * Test data: adult_writer's story "Sala de lectură" with one chapter, read by the support persona
 *   (no other spec keeps reading settings for it). All removed afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';

const readerId = '00000000-0000-4000-8000-000000000011';
const storySlug = 'reader-wide-e2e';
const chapterPath = `/s/${storySlug}/lat00001`;

/** Switches the ad network on with a test account, so the rails have an ad (WIDE-2). */
const networkOnSql = `
  update public.feature_flags set is_enabled = true where key = 'ad_network';
  update public.settings set value = '"ca-pub-1234567890123456"'::jsonb where key = 'ad_network_publisher_id';
  update public.settings set value = '"1234567890"'::jsonb where key = 'ad_network_slot_id';`;

/** Removes the spec's story and the reader's settings, and switches the ad network off. */
function cleanUp() {
  runSql(`update public.feature_flags set is_enabled = false where key = 'ad_network';
    update public.settings set value = '""'::jsonb
      where key in ('ad_network_publisher_id', 'ad_network_slot_id');
    delete from public.reading_settings where user_id = '${readerId}';
    delete from public.chapters where code = 'lat00001';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'support';`);
}

/** The story with one published chapter. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${storySlug}', 'Sala de lectură', 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'lat00001', 1, 'Capitol', 'x', 40, 'published', 'Capitolul lat',
      'Primul paragraf al capitolului.\n\nAl doilea paragraf, cu ceva mai multe cuvinte.', 40, now()
    from public.stories where slug = '${storySlug}';`);
}

/** Opens the chapter as the support persona in a fresh browser (a new device) at a width. */
async function openChapter(browser: Browser, width: number): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  // Nothing reaches Google from a test: the ad network's script is a stub (as in ad-network.spec).
  await context.route('https://pagead2.googlesyndication.com/**', (route) =>
    route.fulfill({ contentType: 'text/javascript', body: '/* stub */' }),
  );
  // The account's language wins over the browser's, so the reader reads in English here.
  runSql(`update public.profiles set locale = 'en' where handle = 'support';`);
  await useSessionInBrowser(context, (await signInPersona('support')).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  const page = await context.newPage();
  await page.goto(chapterPath);
  await expect(page.getByRole('heading', { level: 1, name: 'Capitolul lat' })).toBeVisible();
  return page;
}

/** The reader's side column. */
function sideColumn(page: Page) {
  return page.getByRole('complementary', { name: 'Reading tools' });
}

/** The bar's "Hide the side panel" toggle. */
function sidePanelButton(page: Page) {
  return page.getByRole('button', { name: 'Hide the side panel' });
}

/**
 * Checks that the left rail ends before the paper starts and the right rail starts after it ends,
 * so neither covers the text, and that a rail is no wider than 160 px (WIDE-2).
 *
 * @param page - the reader, with both rails drawn
 */
async function expectRailsBesidePaper(page: Page) {
  const rails = page.locator('[data-ad="rail"]');
  const paper = await page.locator('.tmc-reading-page').boundingBox();
  const left = await rails.first().boundingBox();
  const right = await rails.last().boundingBox();
  // Without a box the check can't pass, so a missing element fails here.
  if (paper === null || left === null || right === null) {
    throw new Error('a rail or the paper has no box');
  }
  expect(left.x + left.width).toBeLessThanOrEqual(paper.x);
  expect(right.x).toBeGreaterThanOrEqual(paper.x + paper.width);
  expect(right.width).toBeLessThanOrEqual(160);
}

test.describe('the wide reader (WIDE-1, board B18)', () => {
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test('the reader hides the side panel, the paper centres and the choice is kept', async ({
    browser,
  }) => {
    // Step 1: at 1440 px the side column shows and its button is pressed.
    const page = await openChapter(browser, 1440);
    await expect(sideColumn(page)).toBeVisible();
    await expect(sidePanelButton(page)).toHaveAttribute('aria-pressed', 'false');
    // Step 2: hiding it centres the paper in the window.
    await sidePanelButton(page).click();
    await expect(sideColumn(page)).toHaveCount(0);
    await expect(sidePanelButton(page)).toHaveAttribute('aria-pressed', 'true');
    const paper = await page.locator('.tmc-reading-page').boundingBox();
    expect(paper).not.toBeNull();
    const paperMiddle = (paper?.x ?? 0) + (paper?.width ?? 0) / 2;
    expect(Math.abs(paperMiddle - 720)).toBeLessThan(40);
    // Step 3: About this story is at the end of the chapter, as on a narrower screen (WIDE-4).
    const endAbout = page.getByTestId('chapter-end-about');
    await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
    await expect(endAbout.getByRole('heading', { name: 'About this story' })).toBeVisible();
    await page.evaluate(() => window.scrollTo(0, 0));
    // Step 4: Aa opens Reading settings under the bar, with the Side panel row at its top.
    await page.getByRole('button', { name: 'Reading settings' }).click();
    const popover = page.locator('.tmc-reader-popover');
    await expect(popover.getByRole('heading', { name: 'Reading settings' })).toBeVisible();
    await expect(popover.getByRole('radio', { name: 'Hide' })).toBeChecked();
    // The panel shows whole, not squeezed into the bar's height.
    const popoverBox = await popover.locator('section').first().boundingBox();
    expect(popoverBox?.height ?? 0).toBeGreaterThan(300);
    // Escape closes it and gives focus back to Aa.
    await page.keyboard.press('Escape');
    await expect(popover.getByRole('heading', { name: 'Reading settings' })).toHaveCount(0);
    await expect(page.getByRole('button', { name: 'Reading settings' })).toBeFocused();
    // Step 5: the hidden reader passes axe and draws no doodle.
    const results = await new AxeBuilder({ page }).analyze();
    const serious = results.violations.filter((violation) =>
      ['serious', 'critical'].includes(violation.impact ?? ''),
    );
    expect(serious).toEqual([]);
    await expectNoDoodles(page);
    await page.context().close();

    // Step 6: a fresh browser opens with the panel still hidden (kept on the account) and Show
    // brings it back.
    await expect
      .poll(() =>
        runSql(`select side_panel from public.reading_settings where user_id = '${readerId}';`),
      )
      .toBe('f');
    const again = await openChapter(browser, 1440);
    await expect(sidePanelButton(again)).toHaveAttribute('aria-pressed', 'true');
    await expect(sideColumn(again)).toHaveCount(0);
    await again.getByRole('button', { name: 'Reading settings' }).click();
    // The segmented control draws its label over the radio, so the reader presses the label.
    const againPopover = again.locator('.tmc-reader-popover');
    await againPopover.locator('label[data-segment]', { hasText: /^Show$/ }).click();
    // The side column is back, and the open panel moves into it.
    await expect(sideColumn(again)).toBeVisible();
    await expect(sideColumn(again).getByRole('radio', { name: 'Show' })).toBeChecked();
    await again.context().close();
  });

  test('once AdSense is live, two thin rails sit beside the paper and stay in view (WIDE-2)', async ({
    browser,
  }) => {
    runSql(networkOnSql);
    const rails = (page: Page) => page.locator('[data-ad="rail"]');
    // Step 1: with the side panel shown there are no rails; the side column has its own advert.
    const page = await openChapter(browser, 1440);
    await expect(sideColumn(page)).toBeVisible();
    await expect(rails(page)).toHaveCount(0);
    // Step 2: hidden, a rail at each edge, each beside the paper and never over it.
    await sidePanelButton(page).click();
    await expect(rails(page)).toHaveCount(2);
    await expect(rails(page).first().getByText('Ad', { exact: true })).toBeVisible();
    await expectRailsBesidePaper(page);
    // Step 3: they stay in view as the reader scrolls.
    await page.mouse.wheel(0, 600);
    await expect(rails(page).last()).toBeInViewport();
    const serious = (await new AxeBuilder({ page }).analyze()).violations.filter((violation) =>
      ['serious', 'critical'].includes(violation.impact ?? ''),
    );
    expect(serious).toEqual([]);
    await page.context().close();
    // Step 4: at 1100 px only the right rail shows, and at 900 px none (the break test).
    const laptop = await openChapter(browser, 1100);
    await expect(rails(laptop).last()).toBeVisible();
    await expect(rails(laptop).first()).toBeHidden();
    await laptop.context().close();
    const narrow = await openChapter(browser, 900);
    await expect(rails(narrow).last()).toBeHidden();
    await expect(rails(narrow).first()).toBeHidden();
    await narrow.context().close();
  });

  test('at 1100 px there is no side column, so no Side panel button or row (break test)', async ({
    browser,
  }) => {
    const page = await openChapter(browser, 1100);
    await expect(sidePanelButton(page)).toHaveCount(0);
    await page.getByRole('button', { name: 'Reading settings' }).click();
    await expect(page.getByRole('heading', { name: 'Reading settings' })).toBeVisible();
    await expect(page.getByRole('radio', { name: 'Hide' })).toHaveCount(0);
    // Nothing scrolls sideways at this width.
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await page.context().close();
  });
});
