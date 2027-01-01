/**
 * The wide reader's row, in a real browser (bundles WIDE-1 and WIDE-2; redrawn to boards B02, B03
 * and B18 in NEWLOOK-5b, the kit's `.rgrid`).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - at 1440 px the text column sits in the middle of the window with nothing beside it but the
 *   rails' places, and the bar has no Side panel button (no board draws one);
 * - Contents opens in a 360 px column in the right rail's place, right of the text, and Escape
 *   closes it; About this story is at the end of the chapter (WIDE-4);
 * - a reader who set "Side panel when a chapter opens" to Hidden (Settings › Reading, board J34)
 *   gets Contents as a small panel under the bar instead, and the text keeps its place;
 * - WIDE-2: once AdSense is live, two thin 160 × 600 rails sit beside the text, never over it,
 *   and stay in view as the reader scrolls; an open panel takes the right rail's place; at
 *   1100 px only the right rail shows, and at 900 px none;
 * - at 1100 px Contents opens in the right column and nothing scrolls sideways (the break test);
 * - the reader passes axe and the no-doodles guard.
 * Test data: adult_writer's story "Sala de lectură" with two chapters, read by the support persona
 *   (no other spec keeps reading settings for it). All removed afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Locator, type Page } from '@playwright/test';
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
    delete from public.chapters where code in ('lat00001', 'lat00002');
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'support';`);
}

/** The story with two published chapters, so the bar has Contents (user story 2.2). */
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
    from public.stories where slug = '${storySlug}';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'lat00002', 2, 'Capitol 2', 'x', 4, 'published', 'Al doilea capitol',
      'Un paragraf scurt.', 4, now()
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
  // Reduce motion stops the bar's and the rails' fades (src/styles/index.css), so axe measures
  // the colours the page settles on, as checkScreen does; a fade caught half-way read as low
  // contrast on the chapter bar after the scroll in the rails test.
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto(chapterPath);
  await expect(page.getByRole('heading', { level: 1, name: 'Capitolul lat' })).toBeVisible();
  return page;
}

/** The reader's panel column (drawn only while a panel is open). */
function sideColumn(page: Page) {
  return page.getByRole('complementary', { name: 'Reading tools' });
}

/** The bar's Contents button. */
function contentsButton(page: Page) {
  return page.getByRole('button', { name: 'Contents', exact: true });
}

/** The box of one element, or a failure when it has none. */
async function boxOf(locator: Locator) {
  const box = await locator.boundingBox();
  if (box === null) throw new Error('the element has no box');
  return box;
}

/**
 * Checks that the left rail ends before the text column starts and the right rail starts after
 * it ends, so neither covers the text, and that a rail is no wider than 160 px (WIDE-2).
 *
 * @param page - the reader, with both rails drawn
 */
async function expectRailsBesideText(page: Page) {
  const rails = page.locator('[data-ad="rail"]');
  const text = await boxOf(page.locator('.tmc-reader-text'));
  const left = await boxOf(rails.first());
  const right = await boxOf(rails.last());
  expect(left.x + left.width).toBeLessThanOrEqual(text.x);
  expect(right.x).toBeGreaterThanOrEqual(text.x + text.width);
  expect(right.width).toBeLessThanOrEqual(160);
}

/** Saves "Side panel when a chapter opens" for the reader, as Settings › Reading does. */
function setSidePanel(isShown: boolean) {
  runSql(`insert into public.reading_settings (user_id, side_panel)
    values ('${readerId}', ${isShown})
    on conflict (user_id) do update set side_panel = excluded.side_panel;`);
}

/** Fails on any serious or critical axe finding on the page. */
async function expectNoSeriousAxe(page: Page) {
  const results = await new AxeBuilder({ page }).analyze();
  const serious = results.violations.filter((violation) =>
    ['serious', 'critical'].includes(violation.impact ?? ''),
  );
  expect(serious).toEqual([]);
}

test.describe('the wide reader (boards B02, B03 and B18)', () => {
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test("the text sits in the middle and Contents opens in the right rail's place", async ({
    browser,
  }) => {
    // Step 1: at 1440 px the text column is in the middle, with no panel and no Side panel button.
    const page = await openChapter(browser, 1440);
    await expect(sideColumn(page)).toHaveCount(0);
    await expect(page.getByRole('button', { name: 'Hide the side panel' })).toHaveCount(0);
    const text = await boxOf(page.locator('.tmc-reader-text'));
    expect(Math.abs(text.x + text.width / 2 - 720)).toBeLessThan(40);
    expect(text.width).toBeLessThanOrEqual(720);
    // Step 2: Contents opens in a 360 px column right of the text, in the right rail's place. The
    // row becomes the kit's .rgrid.open (160 px rail, the text, the 360 px panel, board B03), so
    // the text moves left to make room and keeps its width.
    await contentsButton(page).click();
    await expect(sideColumn(page)).toBeVisible();
    const panel = await boxOf(sideColumn(page));
    const textBesidePanel = await boxOf(page.locator('.tmc-reader-text'));
    expect(panel.width).toBe(360);
    expect(textBesidePanel.width).toBe(text.width);
    expect(panel.x).toBeGreaterThanOrEqual(textBesidePanel.x + textBesidePanel.width);
    expect(panel.x + panel.width).toBeLessThanOrEqual(1440);
    // Step 3: the page passes axe and draws no doodle with the panel open.
    await expectNoSeriousAxe(page);
    await expectNoDoodles(page);
    // Step 4: Escape closes it and gives focus back to Contents.
    await page.keyboard.press('Escape');
    await expect(sideColumn(page)).toHaveCount(0);
    await expect(contentsButton(page)).toBeFocused();
    // Step 5: the box about the story, named by its title, is at the end of the chapter (WIDE-4).
    const endAbout = page.getByTestId('chapter-end-about');
    await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
    await expect(endAbout.getByRole('heading', { name: 'Sala de lectură' })).toBeVisible();
    await page.context().close();
  });

  test('with the side panel set to Hidden, Contents opens under the bar instead', async ({
    browser,
  }) => {
    setSidePanel(false);
    const page = await openChapter(browser, 1440);
    const before = await boxOf(page.locator('.tmc-reader-text'));
    await contentsButton(page).click();
    // No panel column: the list hangs under the bar, and the text doesn't move.
    await expect(sideColumn(page)).toHaveCount(0);
    await expect(page.locator('.tmc-reader-popover').getByRole('link').first()).toBeVisible();
    const after = await boxOf(page.locator('.tmc-reader-text'));
    expect(after.x).toBe(before.x);
    await expectNoSeriousAxe(page);
    await page.context().close();
    setSidePanel(true);
  });

  test('once AdSense is live, two thin rails sit beside the text and stay in view (WIDE-2)', async ({
    browser,
  }) => {
    runSql(networkOnSql);
    const rails = (page: Page) => page.locator('[data-ad="rail"]');
    // Step 1: at 1440 px a rail at each edge, each beside the text and never over it.
    const page = await openChapter(browser, 1440);
    await expect(rails(page)).toHaveCount(2);
    await expect(rails(page).first().getByText('Ad', { exact: true })).toBeVisible();
    await expectRailsBesideText(page);
    // Step 2: they stay in view as the reader scrolls.
    await page.mouse.wheel(0, 600);
    await expect(rails(page).last()).toBeInViewport();
    await expectNoSeriousAxe(page);
    // Step 3: an open panel takes the right rail's place; the left rail stays.
    await page.mouse.wheel(0, -600);
    await contentsButton(page).click();
    await expect(sideColumn(page)).toBeVisible();
    await expect(rails(page).last()).toBeHidden();
    await expect(rails(page).first()).toBeVisible();
    await page.context().close();
    // Step 4: at 1100 px only the right rail shows, and at 900 px none (the break test).
    const laptop = await openChapter(browser, 1100);
    await expect(rails(laptop).last()).toBeVisible();
    await expect(rails(laptop).first()).toBeHidden();
    await laptop.context().close();
    const narrow = await openChapter(browser, 900);
    await expect(rails(narrow)).toHaveCount(0);
    await narrow.context().close();
  });

  test('at 1100 px Contents opens in the right column and nothing scrolls sideways (break test)', async ({
    browser,
  }) => {
    const page = await openChapter(browser, 1100);
    await contentsButton(page).click();
    await expect(sideColumn(page)).toBeVisible();
    const text = await boxOf(page.locator('.tmc-reader-text'));
    const panel = await boxOf(sideColumn(page));
    expect(panel.x).toBeGreaterThanOrEqual(text.x + text.width);
    await page.keyboard.press('Escape');
    await page.getByRole('button', { name: 'Reading settings' }).click();
    await expect(page.getByRole('region', { name: 'Reading settings' })).toBeVisible();
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await page.context().close();
  });
});
