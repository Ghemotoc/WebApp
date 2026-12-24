/**
 * The colour past the page's end, in a real browser (S1-E11-108; Robert, 24 Dec 2026, 13:10 UTC).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, at a phone's width, by day and at night:
 * - at the end of the page, <html> has the footer's colour, which is what Safari shows when the
 *   page is pulled further;
 * - at the top, <html> has the page's colour, and the page itself never changes colour;
 * - the footer runs to the very end of the page, also under the floating tab bar.
 * What it can't prove: the pull itself. Playwright has no elastic scrolling, so that is looked at
 * on an iPhone.
 * Test data: none written.
 */
import { type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expect, test } from './support/test';

/** The colours and places the checks compare. */
interface EndOfPage {
  behindPage: string;
  page: string;
  body: string;
  footer: string;
  spaceUnderFooter: number;
}

/**
 * Reads the colours in force and the space left under the footer.
 *
 * @param page - the browser page
 * @returns the background of <html>, #root, <body> and the footer, and the space in px
 */
function readEndOfPage(page: Page): Promise<EndOfPage> {
  return page.evaluate(() => {
    /** The background colour of the first element that matches. */
    const colourOf = (selector: string) =>
      getComputedStyle(document.querySelector(selector) as Element).backgroundColor;
    const footer = document.querySelector('footer.bg-footer-band') as Element;
    const pageEnd = document.documentElement.getBoundingClientRect().bottom;
    return {
      behindPage: colourOf('html'),
      page: colourOf('#root'),
      body: colourOf('body'),
      footer: colourOf('footer.bg-footer-band'),
      spaceUnderFooter: Math.round(pageEnd - footer.getBoundingClientRect().bottom),
    };
  });
}

for (const colorScheme of ['light', 'dark'] as const) {
  for (const address of ['/', '/discover', '/legal']) {
    test(`${address} goes on in the footer's colour past its end, ${colorScheme}`, async ({
      browser,
    }) => {
      const context = await browser.newContext({
        colorScheme,
        viewport: { width: 390, height: 844 },
      });
      const page = await context.newPage();
      await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
      await page.goto(address);
      await expect(page.getByRole('contentinfo')).toBeVisible();

      // Step 1: at the top, the space past the edge has the page's own colour.
      const atTop = await readEndOfPage(page);
      expect(atTop.behindPage).toBe(atTop.page);
      expect(atTop.footer).not.toBe(atTop.page);
      // Safari lays <body>'s colour over <html>'s, so <body> must have none.
      expect(atTop.body).toBe('rgba(0, 0, 0, 0)');

      // Step 2: at the end it has the footer's, and the page is as it was.
      await expect(async () => {
        await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
        const atEnd = await readEndOfPage(page);
        expect(atEnd.behindPage).toBe(atEnd.footer);
        expect(atEnd.page).toBe(atTop.page);
        expect(atEnd.spaceUnderFooter).toBe(0);
      }).toPass();

      // Step 3: back at the top, the page's colour returns.
      await page.evaluate(() => window.scrollTo(0, 0));
      await expect.poll(async () => (await readEndOfPage(page)).behindPage).toBe(atTop.page);
      await context.close();
    });
  }
}
