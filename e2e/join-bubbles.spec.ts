/**
 * The Join page's speech bubbles never cover the big title or the lead (boards H01 and H01d; join
 * page fixes, Robert, 12 Dec 2026, 16:21 to 16:36 UTC: "the first bubble overlaps the end of
 * 'Read more.'").
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - at 1024, 1280, 1440 and 1920 px and on a phone, in English and Romanian, by day and at night,
 *   no bubble's box meets the words of the title or of the lead, and the two bubbles don't meet;
 * - at 1440 px in English the bubbles float beside the title as the board draws them.
 * How it measures: where the letters are on each line (a Range over the text gives each line's
 * box, and the font's measurements say how far above and below the baseline the letters reach),
 * not the h1's box, because the board deliberately floats the white bubble inside the h1's box,
 * to the right of "Read more.".
 * Test data: none (the page is open to visitors).
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';
import { LANGUAGE_STORAGE_KEY } from './support/accessibility';

/** A box on the page, in pixels. */
interface Box {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** What the page measured: the words' lines and the bubbles. */
interface Measured {
  mode: string | null;
  wordLines: Box[];
  bubbles: Box[];
}

/**
 * Opens /sign-up as a visitor at a width, in a language and a theme.
 *
 * @param browser - the test's browser
 * @param width - the window width in pixels
 * @param language - 'en' or 'ro'
 * @param theme - 'day' or 'night'
 * @returns the page, with the title showing
 */
async function openJoin(
  browser: Browser,
  width: number,
  language: 'en' | 'ro',
  theme: 'day' | 'night',
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 1000 } });
  await context.addInitScript(
    ([languageKey, themeKey, chosenLanguage, chosenTheme]) => {
      localStorage.setItem(languageKey, chosenLanguage);
      localStorage.setItem(themeKey, chosenTheme);
    },
    [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY, language, theme] as const,
  );
  const page = await context.newPage();
  await page.goto('/sign-up');
  await expect(page.locator('[data-join-bubbles]')).toBeAttached();
  // The fonts change the words' widths, so the bubbles are placed again once they arrive.
  await page.evaluate(() => document.fonts.ready);
  return page;
}

/**
 * Measures where the letters of the title and the lead sit, and the bubbles' boxes.
 *
 * @param page - the Join page
 * @returns the measurements, in page pixels
 */
async function measure(page: Page): Promise<Measured> {
  const wrapper = page.locator('[data-join-bubbles]');
  // Step 1: where the letters of each title line and of the lead are.
  const wordLines = await wrapper.evaluate((element) => {
    const title = (element.parentElement as HTMLElement).querySelector('h1') as HTMLElement;
    const lead = title.nextElementSibling as HTMLElement;
    const canvas = document.createElement('canvas').getContext('2d') as CanvasRenderingContext2D;
    const boxes: { left: number; top: number; right: number; bottom: number }[] = [];
    for (const piece of [...Array.from(title.children), lead]) {
      // The font's own numbers say where the letters start and stop inside a line's text box
      // (the box runs from the font's top to its bottom, which for Literata is well above the
      // capitals at a line height of 1).
      const style = getComputedStyle(piece);
      canvas.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
      const metrics = canvas.measureText(piece.textContent ?? '');
      const range = document.createRange();
      range.selectNodeContents(piece);
      for (const rect of Array.from(range.getClientRects())) {
        if (rect.width < 1) continue;
        const baseline = rect.top + metrics.fontBoundingBoxAscent;
        boxes.push({
          left: rect.left,
          top: baseline - metrics.actualBoundingBoxAscent,
          right: rect.right,
          bottom: baseline + metrics.actualBoundingBoxDescent,
        });
      }
    }
    return boxes;
  });
  // Step 2: the bubbles' boxes, and whether they float.
  const bubbles: Box[] = [];
  for (const bubble of await wrapper.locator('p').all()) {
    const box = await bubble.boundingBox();
    if (box === null) continue;
    bubbles.push({ left: box.x, top: box.y, right: box.x + box.width, bottom: box.y + box.height });
  }
  return { mode: await wrapper.getAttribute('data-join-bubbles'), wordLines, bubbles };
}

/**
 * Whether two boxes share any area.
 *
 * @param first - one box
 * @param second - the other
 * @returns true when they overlap
 */
function overlaps(first: Box, second: Box): boolean {
  return (
    first.left < second.right &&
    second.left < first.right &&
    first.top < second.bottom &&
    second.top < first.bottom
  );
}

test.describe('the Join page’s bubbles stay off the title', () => {
  for (const language of ['en', 'ro'] as const) {
    for (const theme of ['day', 'night'] as const) {
      for (const width of [390, 1024, 1280, 1440, 1920]) {
        test(`no bubble covers a word at ${width} px, ${language}, ${theme}`, async ({
          browser,
        }) => {
          const page = await openJoin(browser, width, language, theme);
          const { wordLines, bubbles } = await measure(page);
          expect(wordLines.length, 'the title and lead were measured').toBeGreaterThan(2);
          for (const [index, bubble] of bubbles.entries()) {
            for (const line of wordLines) {
              expect(overlaps(bubble, line), `bubble ${index + 1} covers words`).toBe(false);
            }
          }
          const [white, yellow] = bubbles;
          if (white !== undefined && yellow !== undefined) {
            expect(overlaps(white, yellow), 'the two bubbles meet').toBe(false);
          }
          await page.context().close();
        });
      }
    }
  }

  test('at 1440 px in English the bubbles float beside the title, as on board H01d', async ({
    browser,
  }) => {
    const page = await openJoin(browser, 1440, 'en', 'day');
    expect((await measure(page)).mode).toBe('floating');
    await page.context().close();
  });
});
