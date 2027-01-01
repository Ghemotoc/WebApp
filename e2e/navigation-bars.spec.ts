/**
 * The navigation bars' place on the page.
 *
 * What this proves, in a real browser:
 * - from 1024 px the website top bar is one flat strip across the whole window, 72 px tall, with
 *   the logo 64 px in from 1,200 px and 32 px below, and no blur or shadow (NEWLOOK-2, boards A01
 *   and A02 of the website new look; it replaces the floating pill of GLASS-4 and CALM-9);
 * - a visitor's top bar stays on one line in ten languages, from 1024 px (S1-E18-59);
 * - under 1024 px (the phone header's logo and account tools) the column stays at least 10 px inside them;
 * - on the narrowest phones (320 px) the Write and Legal pages still fit: nothing pushes the page
 *   sideways (CLAUDE.md rule 21). Before GLASS-4's fit fixes the "Write chapter one" button and
 *   the legal draft pill spilled past the screen edge.
 * Who runs it: `npm run test:e2e`. What it calls: the seed persona adult_writer (who has stories).
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';

/** How far inside the bar the column starts and ends, in px. */
interface ColumnInset {
  left: number;
  right: number;
}

/** Measures the first page column's content box against the bar (the element at barSelector). */
async function measureInset(page: Page, barSelector: string): Promise<ColumnInset> {
  return page.evaluate((selector) => {
    const bar = document.querySelector(selector);
    const column = document.querySelector('main [data-page-column], [data-page-column]');
    if (bar === null || column === null) throw new Error('The bar or the page column is missing.');
    const barBox = bar.getBoundingClientRect();
    const columnBox = column.getBoundingClientRect();
    const style = getComputedStyle(column);
    // The column's padding is its side space, so its content starts after the padding.
    const contentLeft = columnBox.left + parseFloat(style.paddingLeft);
    const contentRight = columnBox.right - parseFloat(style.paddingRight);
    return { left: contentLeft - barBox.left, right: barBox.right - contentRight };
  }, barSelector);
}

/** The bar's side space at each computer width (kit/ag.css .bar: 64 px, 32 px under 1,200 px). */
const barSideSpace: Record<number, number> = { 1920: 64, 1440: 64, 1024: 32 };

for (const width of [1920, 1440, 1024]) {
  test(`at ${String(width)} px the top bar is one flat 72 px strip across the window`, async ({
    browser,
  }) => {
    const context = await browser.newContext({ viewport: { width, height: 900 } });
    const page = await context.newPage();
    await page.goto('/discover');
    const bar = page.locator('header.site-bar');
    await expect(bar).toBeVisible();
    const measured = await bar.evaluate((element) => {
      const box = element.getBoundingClientRect();
      const logo = element.querySelector('a');
      const style = getComputedStyle(element);
      return {
        left: box.left,
        width: box.width,
        height: box.height,
        logoLeft: logo === null ? -1 : logo.getBoundingClientRect().left,
        windowWidth: document.documentElement.clientWidth,
        blur: style.backdropFilter,
        shadow: style.boxShadow,
      };
    });
    // Edge to edge, 72 px tall, the logo at the bar's side space, and nothing glass.
    expect(measured.left).toBe(0);
    expect(Math.abs(measured.width - measured.windowWidth)).toBeLessThanOrEqual(0.5);
    expect(Math.abs(measured.height - 72)).toBeLessThanOrEqual(0.5);
    expect(Math.abs(measured.logoLeft - (barSideSpace[width] ?? 0))).toBeLessThanOrEqual(0.5);
    expect(measured.blur === 'none' || measured.blur === '').toBe(true);
    expect(measured.shadow).toBe('none');
    await context.close();
  });
}

test.describe('in ten languages', () => {
  test.beforeAll(() => openReleasedLanguages());
  test.afterAll(() => closeReleasedLanguages());

  test('the top bar of a visitor stays on one line at every computer width', async ({ page }) => {
    test.setTimeout(90_000);
    const bar = page.locator('header.site-bar');
    for (const language of ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) {
      await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
        LANGUAGE_STORAGE_KEY,
        language,
      ] as const);
      await page.setViewportSize({ width: 1024, height: 700 });
      await page.goto('/help');
      await expect(page.locator('html')).toHaveAttribute('lang', language);
      await expect(bar.locator('a[href="/sign-up"]')).toBeVisible();
      // The widths just beside each step of the bar (1,100, 1,200 and 1,320 px) are the tight ones.
      for (const width of [1024, 1100, 1199, 1200, 1280, 1319, 1320, 1366]) {
        await page.setViewportSize({ width, height: 700 });
        const where = `${language} at ${String(width)} px`;
        // A bar of two lines is 97 px tall.
        await expect(bar, `one line, ${where}`).toHaveCSS('height', /^7[23](\.\d+)?px$/);
      }
    }
  });
});

// Under 1024 px the bar is the phone header: one flat strip whose logo and account tools sit 16 px
// in from the screen edges
// (PhoneHeader). The column's side space there is at least 26 px, so it stays inside them.
for (const width of [768, 390]) {
  test(`at ${String(width)} px the page column sits at least 10 px inside the phone header`, async ({
    browser,
  }) => {
    const context = await browser.newContext({ viewport: { width, height: 900 } });
    const page = await context.newPage();
    await page.goto('/discover');
    await expect(page.locator('header').first()).toBeVisible();
    // The page column comes with the lazily loaded page, after the header.
    await expect(page.locator('[data-page-column]').first()).toBeVisible();
    const inset = await measureInset(page, 'header');
    // The header's own 14 px side padding is where its pills start and end.
    expect(inset.left - 14).toBeGreaterThanOrEqual(10);
    expect(inset.right - 14).toBeGreaterThanOrEqual(10);
    await context.close();
  });
}

test('on a 320 px phone the Write and Legal pages do not scroll sideways', async ({ browser }) => {
  const context = await browser.newContext({ viewport: { width: 320, height: 700 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  const page = await context.newPage();
  for (const address of ['/write', '/legal']) {
    await page.goto(address);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    const spill = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(spill, `${address} is wider than the screen`).toBeLessThanOrEqual(0);
  }
  await context.close();
});
