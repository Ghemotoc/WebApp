/**
 * The reader's reading settings, in a real browser (story S1-E4-02; board 3.5 Reader).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the settings bar (board B04, NEWLOOK-5b) offers Paper (White, Sepia, Grey, Black), the typeface (with OpenDyslexic), text
 *   size, and line spacing and line width under More options, and each change shows on the text
 *   at once (first criterion; BOOKS B04, user story 2.4);
 * - the settings are saved to the account: a fresh browser (another device) opens the chapter
 *   with them (second criterion);
 * - with the device set to larger text, the default size follows it until the reader picks one,
 *   and the "Use the device's size" switch under More options brings it back (third criterion);
 * - Escape closes the bar and puts focus back on Aa;
 * - time left sits in the chapter bar by default; "On the page" puts back the floating pill and
 *   takes the minutes out of the bar, and the choice is saved (CALM-5, handover Step 4, points 11
 *   and 12); Reading settings and a paragraph's comments are never open together;
 * - the open bar passes axe at 390 px in ro and en, on Black paper, and fits at 320 px;
 * - the chosen paper colours the whole reading area under the bars, edge to edge at 1440 and
 *   390 px, and the text sits in no inner box; Black paper writes the story text in #ECE7EF
 *   (V82, Robert, 12 Dec 2026; board note B04-ReaderSettings).
 * Test data: adult_writer's story "Ploaia de joi" with one chapter; pending_check reads it
 *   (no other spec reads as pending_check in the reader). All removed afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const readerId = '00000000-0000-4000-8000-000000000005';
const storySlug = 'reading-settings-e2e';
const chapterPath = `/s/${storySlug}/setari01`;

/** Removes the spec's story and the reader's settings. */
function cleanUp() {
  runSql(`delete from public.reading_settings where user_id = '${readerId}';
    delete from public.chapters where code = 'setari01';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'pending_check';`);
}

/**
 * The story with one published chapter, long enough to run past a 400 px window: since board B02
 * (NEWLOOK-5b) the White paper has no padding, and two paragraphs alone would fit, leaving no
 * time left to show.
 */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${storySlug}', 'Ploaia de joi', 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'setari01', 1, 'Capitol', 'x', 40, 'published', 'Capitolul unu',
      'Primul paragraf al capitolului.\n\nAl doilea paragraf, cu ceva mai multe cuvinte.'
        || repeat('\n\nÎncă un paragraf, ca textul să treacă de fereastră.', 6), 40, now()
    from public.stories where slug = '${storySlug}';`);
}

/** Options for a fresh browser: the language and, for the third criterion, the device's text size. */
interface OpenOptions {
  language?: 'en' | 'ro';
  signedIn?: boolean;
  rootFontSize?: number;
}

/** Opens the chapter in a fresh browser context (a new device). */
async function openChapter(browser: Browser, options: OpenOptions = {}): Promise<Page> {
  const { language = 'en', signedIn = true, rootFontSize } = options;
  const context = await browser.newContext();
  if (signedIn) {
    runSql(`update public.profiles set locale = '${language}' where handle = 'pending_check';`);
    await useSessionInBrowser(context, (await signInPersona('pending_check')).session);
  }
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  // A device set to larger text raises the root font size, as browsers do (S1-E4-02).
  if (rootFontSize !== undefined) {
    await context.addInitScript((size) => {
      document.addEventListener('DOMContentLoaded', () => {
        document.documentElement.style.fontSize = `${size}px`;
      });
    }, rootFontSize);
  }
  const page = await context.newPage();
  await page.goto(chapterPath);
  await expect(page.getByRole('heading', { level: 1, name: 'Capitolul unu' })).toBeVisible();
  return page;
}

/**
 * Sets the text size with the settings bar's A− and A+ (board B04), one pixel a press.
 *
 * @param page - the open chapter, with Reading settings open
 * @param wanted - the size in px
 */
async function setTextSize(page: Page, wanted: number) {
  const bar = page.getByRole('region', { name: 'Reading settings' });
  const current = Number.parseInt(await textStyle(page, 'fontSize'), 10);
  const button = wanted > current ? 'Larger text' : 'Smaller text';
  for (let press = 0; press < Math.abs(wanted - current); press += 1) {
    await bar.getByRole('button', { name: button }).click();
  }
  await expect(bar.getByRole('group', { name: 'Text size' })).toContainText(`${wanted} px`);
}

/** The chapter text's computed style. */
function textStyle(page: Page, property: 'fontSize' | 'fontFamily' | 'lineHeight') {
  return page
    .locator('.tmc-chapter-text--reader')
    .evaluate((element, name) => getComputedStyle(element)[name], property);
}

test.describe('reading settings (S1-E4-02)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test('every setting changes the text at once and follows the reader to another device', async ({
    browser,
  }) => {
    const page = await openChapter(browser);
    await page.getByRole('button', { name: 'Reading settings' }).click();
    const panel = page.getByRole('region', { name: 'Reading settings' });
    await panel.locator('label', { hasText: 'OpenDyslexic' }).click();
    await expect.poll(() => textStyle(page, 'fontFamily')).toContain('OpenDyslexic');
    await setTextSize(page, 24);
    await expect.poll(() => textStyle(page, 'fontSize')).toBe('24px');
    // Line spacing and line width sit under More options (board B04-ReaderSettings).
    await panel.getByRole('button', { name: 'More options' }).click();
    // Board B04's segments are labels over hidden radios, so the reader presses the words.
    await panel
      .getByRole('group', { name: 'Line spacing' })
      .locator('label', { hasText: 'Wide' })
      .click();
    await expect.poll(() => textStyle(page, 'lineHeight')).toBe('48px');
    await panel
      .getByRole('group', { name: 'Line width' })
      .locator('label', { hasText: 'Narrow' })
      .click();
    // The 560 px column plus the room on its right for the paragraphs' note counts (64 px from
    // 1024 px, board B03; NEWLOOK-5b).
    await expect(page.locator('article')).toHaveCSS('max-width', '624px');
    await panel.locator('label', { hasText: 'Grey' }).click();
    // V82: the paper colours the reading area under the bars, not a box around the text.
    await expect(page.getByTestId('reading-area')).toHaveCSS(
      'background-color',
      'rgb(237, 237, 237)',
    );
    // Saved once the changes stop.
    await expect
      .poll(() =>
        runSql(`select font || ' ' || text_size || ' ' || line_spacing || ' ' || line_width || ' ' || paper
          from public.reading_settings where user_id = '${readerId}';`).trim(),
      )
      .toBe('dyslexia_friendly 24 wide narrow grey');
    await page.context().close();
    // Another device opens the chapter with the same settings.
    const again = await openChapter(browser);
    await expect.poll(() => textStyle(again, 'fontSize')).toBe('24px');
    await expect(again.locator('.tmc-reading-page--grey')).toBeVisible();
  });

  test("the default size follows the device's larger text until the reader picks one", async ({
    browser,
  }) => {
    runSql(`delete from public.reading_settings where user_id = '${readerId}';`);
    const page = await openChapter(browser, { rootFontSize: 20 });
    await expect.poll(() => textStyle(page, 'fontSize')).toBe('25px');
    await page.getByRole('button', { name: 'Reading settings' }).click();
    const panel = page.getByRole('region', { name: 'Reading settings' });
    await expect(panel.getByRole('group', { name: 'Text size' })).toContainText('25 px');
    await panel.getByRole('button', { name: 'More options' }).click();
    const followDevice = panel.getByRole('switch', { name: 'Use the device’s size' });
    await expect(followDevice).toBeChecked();
    await setTextSize(page, 22);
    await expect.poll(() => textStyle(page, 'fontSize')).toBe('22px');
    await expect(followDevice).not.toBeChecked();
    await followDevice.click();
    await expect.poll(() => textStyle(page, 'fontSize')).toBe('25px');
  });

  test('Escape closes the panel and focus goes back to its button', async ({ browser }) => {
    const page = await openChapter(browser);
    const button = page.getByRole('button', { name: 'Reading settings' });
    await button.click();
    // Board B04: the bar has no heading; opening it moves focus into the bar itself.
    await expect(page.getByRole('region', { name: 'Reading settings' })).toBeFocused();
    await page.keyboard.press('Escape');
    await expect(page.getByRole('region', { name: 'Reading settings' })).toBeHidden();
    await expect(button).toBeFocused();
    await expect(button).toHaveAttribute('aria-expanded', 'false');
  });

  test('time left shows in the bar until the reader puts it on the page', async ({ browser }) => {
    runSql(`delete from public.reading_settings where user_id = '${readerId}';`);
    const page = await openChapter(browser);
    await page.setViewportSize({ width: 1280, height: 400 });
    // Step 1: the default, in the bar, and no floating pill.
    const barMeta = page.getByTestId('chapter-bar-meta');
    // Board B02: the meta follows the story's title in the bar, after a middle dot; V85 puts the
    // chapter's words between its place and the minutes once the story page has loaded.
    await expect(barMeta).toHaveText('· Chapter 1 · 40 words · 1 min left');
    await expect(page.getByTestId('reading-time-left')).toHaveCount(0);
    // Step 2: On the page: the pill comes back and the bar keeps only the place.
    await page.getByRole('button', { name: 'Reading settings' }).click();
    const panel = page.getByRole('region', { name: 'Reading settings' });
    // Time left sits under More options (board B04).
    await panel.getByRole('button', { name: 'More options' }).click();
    await panel.locator('label', { hasText: 'On the page' }).click();
    await expect(barMeta).toHaveText('· Chapter 1 · 40 words');
    await expect(page.getByTestId('reading-time-left')).toHaveText('1 min left');
    await expect
      .poll(() =>
        runSql(
          `select time_left from public.reading_settings where user_id = '${readerId}';`,
        ).trim(),
      )
      .toBe('page');
    // Step 3: a paragraph's comments close Reading settings (never both open).
    await page.setViewportSize({ width: 1280, height: 900 });
    await page.locator('.tmc-paragraph-marker').first().click();
    await expect(panel).toBeHidden();
    await expect(page.getByRole('button', { name: 'Reading settings' })).toHaveAttribute(
      'aria-expanded',
      'false',
    );
    await page.context().close();
  });

  for (const language of ['ro', 'en'] as const) {
    test(`axe: the open settings bar on Black paper at 390 px, ${language}, fitting at 320 px`, async ({
      browser,
    }) => {
      runSql(`insert into public.reading_settings (user_id, paper) values ('${readerId}', 'black')
        on conflict (user_id) do update set paper = 'black';`);
      const page = await openChapter(browser, { language });
      await page.emulateMedia({ reducedMotion: 'reduce' });
      await page.setViewportSize({ width: 390, height: 900 });
      const buttonName = language === 'ro' ? 'Setări de citire' : 'Reading settings';
      await page.getByRole('button', { name: buttonName }).click();
      const results = await new AxeBuilder({ page })
        .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
        .analyze();
      const serious = results.violations.filter(
        (violation) => violation.impact === 'serious' || violation.impact === 'critical',
      );
      expect(serious).toEqual([]);
      await page.setViewportSize({ width: 320, height: 900 });
      const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(pageWidth).toBeLessThanOrEqual(320);
    });
  }

  test('the chosen paper fills the reading area edge to edge, with no box around the text (V82)', async ({
    browser,
  }) => {
    runSql(`insert into public.reading_settings (user_id, paper) values ('${readerId}', 'sepia')
      on conflict (user_id) do update set paper = 'sepia';`);
    const page = await openChapter(browser);
    await page.setViewportSize({ width: 1440, height: 900 });
    const area = page.getByTestId('reading-area');
    // Sepia #FFFBF2 colours the area from the window's left edge to its right, behind the rails.
    await expect(area).toHaveCSS('background-color', 'rgb(255, 251, 242)');
    await expectFromEdgeToEdge(page, 1440);
    // It starts right under the bars.
    const barBox = await page.locator('.tmc-chapter-bar').boundingBox();
    const areaBox = await area.boundingBox();
    expect(Math.abs((areaBox?.y ?? 0) - ((barBox?.y ?? 0) + (barBox?.height ?? 0)))).toBeLessThan(
      2,
    );
    // The text sits in no inner box: no fill, corner, border or shadow on the chapter's column.
    const column = page.getByTestId('chapter-page');
    await expect(column).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
    await expect(column).toHaveCSS('border-top-left-radius', '0px');
    await expect(column).toHaveCSS('padding-left', '0px');
    await expect(column).toHaveCSS('box-shadow', 'none');
    await expect(column).toHaveCSS('border-top-width', '0px');
    // Phones: the paper still runs to both edges.
    await page.setViewportSize({ width: 390, height: 844 });
    await expectFromEdgeToEdge(page, 390);
    await page.context().close();
    // Black: the dark paper #141416 with the story text in #ECE7EF, while the bars stay as they are.
    runSql(`update public.reading_settings set paper = 'black' where user_id = '${readerId}';`);
    const dark = await openChapter(browser);
    await expect(dark.getByTestId('reading-area')).toHaveCSS('background-color', 'rgb(20, 20, 22)');
    await expect(dark.locator('.tmc-chapter-text--reader')).toHaveCSS(
      'color',
      'rgb(236, 231, 239)',
    );
    await expect(dark.getByTestId('chapter-bar')).not.toHaveCSS(
      'background-color',
      'rgb(20, 20, 22)',
    );
    await dark.context().close();
    runSql(`delete from public.reading_settings where user_id = '${readerId}';`);
  });
});

/**
 * Checks the reading area runs from the window's left edge to its right (V82). The right edge may
 * stop short by a scrollbar's width, which 100vw leaves out under the page's sideways clip.
 *
 * @param page - the open chapter
 * @param width - the window's width in px
 */
async function expectFromEdgeToEdge(page: Page, width: number) {
  const box = await page.getByTestId('reading-area').boundingBox();
  expect(box).not.toBeNull();
  expect(box?.x ?? 1).toBeLessThanOrEqual(0.5);
  expect((box?.x ?? 0) + (box?.width ?? 0)).toBeGreaterThanOrEqual(width - 20);
}
