/**
 * A writing guide with every visual block, in a real browser (story S1-E11-126; boards A13n).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor sees the blocks between the paragraphs, opens the answers with the keyboard and then
 *   sees the phrases marked; the sample of the challenge stays closed until asked for;
 * - a tick is not kept when the page loads again, as the page says;
 * - the picture stands beside the title on a wide screen and under it on a phone, and is never cropped;
 * - the first HTML holds the words of the blocks;
 * - the page passes axe and fits, answers open, at 390, 768 and 1440 px by day and at night, fits at
 *   320 px and with the text running right to left, and keeps the look rules.
 * Test data: the guide in src/test/fixtures/guideWithBlocks.ts, published here and removed after.
 */
import AxeBuilder from '@axe-core/playwright';
import type { Page } from '@playwright/test';

import { guideWithBlocks } from '../src/test/fixtures/guideWithBlocks';
import { checkScreen, screenWidths } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { expect, test } from './support/test';

const guideKey = 'e2e-every-block';
const address = `/guides/start/${guideKey}`;

/** Takes the test's guide away. */
function removeGuide(): void {
  runSql(`delete from public.cms_versions
    where content_kind = 'guide' and entry_key = '${guideKey}';`);
}

/** Opens the guide and waits for its title. */
async function openGuide(page: Page): Promise<void> {
  await page.goto(address);
  await expect(page.getByRole('heading', { level: 1, name: guideWithBlocks.title })).toBeVisible();
}

/** How many pixels the page is wider than its window. */
function extraWidth(page: Page): Promise<number> {
  return page.evaluate(
    () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
  );
}

test.describe('The blocks of a writing guide (S1-E11-126)', () => {
  // English pages at their plain addresses: an English browser stays there (LANG-3).
  test.use({ locale: 'en-GB' });

  test.beforeAll(() => {
    removeGuide();
    const json = JSON.stringify(guideWithBlocks).replaceAll("'", "''");
    runSql(`insert into public.cms_versions (content_kind, entry_key, market_code, language_code,
        content, status, show_from, published_at)
      values ('guide', '${guideKey}', null, 'en', '${json}'::jsonb, 'published',
        public.romania_today(), now());`);
  });
  test.afterAll(removeGuide);

  test('a visitor opens the answers with the keyboard, and then sees the phrases marked', async ({
    page,
  }) => {
    await openGuide(page);
    const scenes = page
      .getByRole('list', { name: 'Steps' })
      .getByRole('listitem')
      .filter({ has: page.getByRole('heading', { level: 2, name: 'Compare two drafts' }) });
    await expect(scenes.locator('mark')).toHaveCount(0);
    // Step 1: Enter on "Show the answers" opens the notes and marks the phrases.
    await scenes.getByText('Show the answers').focus();
    await page.keyboard.press('Enter');
    await expect(scenes.getByText('She hides what she thinks.')).toBeVisible();
    await expect(scenes.locator('mark')).toHaveText([/^she meant never/, /^told everybody why/]);
    // Step 2: the sample shows only when it is asked for.
    const sample = page.getByText('The seal cracked. Jonas read one line and sat down.');
    await expect(sample).toBeHidden();
    await page.getByText('See how I did it').click();
    await expect(sample).toBeVisible();
  });

  test('a tick is gone when the page loads again', async ({ page }) => {
    await openGuide(page);
    const box = page.getByRole('checkbox', { name: 'Does Mara still hate boats?' });
    await box.check();
    await page.reload();
    await expect(box).not.toBeChecked();
  });

  test('the picture stands beside the title on a wide screen, under it on a phone, and whole', async ({
    page,
  }) => {
    for (const width of [1440, 390]) {
      await page.setViewportSize({ width, height: 900 });
      await openGuide(page);
      const picture = page.getByRole('img', { name: guideWithBlocks.pictureAlt });
      await expect
        .poll(() => picture.evaluate((image) => (image as HTMLImageElement).naturalWidth))
        .toBeGreaterThan(0);
      const box = await picture.boundingBox();
      const title = await page.getByRole('heading', { level: 1 }).boundingBox();
      if (box === null || title === null) throw new Error('The picture or title is not drawn.');
      expect(box.y > title.y + title.height).toBe(width === 390);
      expect(box.height).toBeLessThanOrEqual(width === 390 ? 320 : 560);
      // The same shape as the file, so nothing is cut off.
      const { width: fileWidth, height: fileHeight } = guideWithBlocks.picture;
      expect(box.width / box.height).toBeCloseTo(fileWidth / fileHeight, 1);
    }
  });

  test('a jump back to the top marks the first step again', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 700 });
    await openGuide(page);
    await page.evaluate(() => document.getElementById('step-4')?.scrollIntoView());
    await expect(page.getByRole('button', { name: /^4 of 4/ })).toBeVisible();
    await page.evaluate(() => scrollTo({ top: 0, behavior: 'instant' }));
    await expect(page.getByRole('button', { name: /^1 of 4/ })).toBeAttached();
  });

  test('a mark keeps its last word, its number and the sign after it on one line', async ({
    page,
  }) => {
    // Many widths, so the line breaks at many places.
    await openGuide(page);
    for (let width = 320; width <= 400; width += 8) {
      await page.setViewportSize({ width, height: 800 });
      const heights = await page
        .locator('mark > span:last-child')
        .evaluateAll((ends) => ends.map((end) => end.getClientRects().length));
      expect(heights, `at ${width} px`).toEqual([1, 1]);
    }
  });

  test("the page's first HTML holds the words of the blocks", async ({ request }) => {
    const response = await request.get(address, {
      headers: { 'Sec-Fetch-Dest': 'document', Accept: 'text/html' },
    });
    const html = await response.text();
    expect(html).toContain('The storm starts.');
    expect(html).toContain('Nobody says what the letter holds.');
  });

  for (const width of screenWidths) {
    test(`the guide at ${width} px passes axe and fits, by day and at night`, async ({
      browser,
    }) => {
      for (const theme of ['light', 'night'] as const) {
        const context = await browser.newContext();
        const page = await context.newPage();
        await checkScreen(page, { address, width, theme, language: 'en' });
        // Once more with the answers and the sample open.
        await page.getByText('Show the answers').click();
        await page.getByText('See how I did it').click();
        await expect(page.locator('mark')).toHaveCount(4);
        const { violations } = await new AxeBuilder({ page }).include('main').analyze();
        expect(violations.filter(({ impact }) => /serious|critical/.test(impact ?? ''))).toEqual(
          [],
        );
        expect(await extraWidth(page)).toBeLessThanOrEqual(0);
        await context.close();
      }
    });
  }

  test('the guide fits at 320 px and with the text running right to left', async ({ page }) => {
    for (const width of [320, 768, 1440]) {
      await page.setViewportSize({ width, height: 900 });
      await openGuide(page);
      expect(await extraWidth(page)).toBeLessThanOrEqual(0);
      await page.evaluate(() => document.documentElement.setAttribute('dir', 'rtl'));
      expect(await extraWidth(page)).toBeLessThanOrEqual(0);
    }
  });

  test('the guide keeps the look rules', async ({ page }) => {
    await openGuide(page);
    await page.getByText('Show the answers').click();
    await expectLookRules(page);
  });
});
