/**
 * The footer's "About the apps" and "For partners" in a real browser (Robert, 25 Nov 2026,
 * 09:50 UTC: no widget missing between the canvas and the live site, and editable from the back
 * end).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "The apps" rests (S1-E20-19): its address opens the home page and no link leads to it;
 * - "For partners" opens /c/partners ("Team up with us", S1-E20-16), whose last button leads to Contact
 *   us; on a phone its four cards stay open and only the hero has a main button;
 * - "About us" (bundle ABOUT-1) opens /c/about through /about, with the brand name filled in and
 *   a last button to Contact us;
 * - every page passes axe at 390, 768 and 1440 px, light and night, ro and en.
 * Test data: the pages the migrations seed; nothing is written.
 */
import { type Page } from '@playwright/test';
import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { expect, test } from './support/test';

/**
 * Opens the home page in English, signed out.
 *
 * @param page - the browser page
 */
async function openHomeInEnglish(page: Page): Promise<void> {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto('/');
}

test.describe('footer pages', () => {
  // S1-E20-19: the page rests until the apps can be downloaded (src/lib/restingPages.ts).
  for (const [address, home] of [
    ['/c/apps', '/'],
    ['/ro/c/apps', '/ro'],
  ] as const) {
    test(`an old link to ${address} opens the home page, and no footer link leads there`, async ({
      page,
      request,
    }) => {
      // Step 1: the forward is for now, not for good, because the page comes back.
      const answer = await request.get(address, { maxRedirects: 0 });
      expect(answer.status()).toBe(302);
      expect(answer.headers().location).toBe(home);
      // Step 2: a visitor lands on the home page, not on an error.
      await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
      await page.goto(address);
      await expect(page).toHaveURL(new URL(home, page.url()).href);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      // Step 3: the footer has its other links, and none to the resting page.
      const footer = page.getByRole('contentinfo');
      await expect(footer.locator('a[href$="/c/partners"]')).toBeVisible();
      await expect(page.locator('a[href*="/c/apps"]')).toHaveCount(0);
    });
  }

  test('For partners opens at its address and ends with a button to Contact us', async ({
    page,
  }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/partners');
    await expect(page).toHaveURL(/\/c\/partners$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Team up with us' })).toBeVisible();
    await page.getByRole('region', { name: 'Tell us your idea' }).getByRole('link').click();
    await expect(page).toHaveURL(/\/contact$/);
  });

  test('Team up with us names the product in its tab, shows four open cards on a phone and one main button', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/partners');
    const main = page.getByRole('main');
    await expect(main.getByRole('heading', { level: 3 })).toHaveText([
      'Schools',
      'Libraries and festivals',
      'Publishers',
      'Sponsors',
    ]);
    // Every card is open, one under the other.
    await expect(main.getByText('There are no ads on')).toBeVisible();
    await expect(main.locator('details')).toHaveCount(0);
    const lefts = await main
      .getByRole('heading', { level: 3 })
      .evaluateAll((titles) => titles.map((title) => title.getBoundingClientRect().left));
    expect(new Set(lefts).size).toBe(1);
    // One raspberry button; the closing box repeats the address with the quiet one.
    await expect(main.locator('.button-main')).toHaveCount(1);
    await expect(main.getByRole('link', { name: 'For teachers' })).toHaveAttribute(
      'href',
      '/c/teachers',
    );
    await expect(page).toHaveTitle(/^Partner with (?!\{\{)/);
  });

  test('Team up with us keeps the look rules by day and at night, and fits a narrow phone in German', async ({
    page,
  }) => {
    const title = page.getByRole('heading', { level: 1 });
    await page.goto('/c/partners');
    await expect(title).toBeVisible();
    await expectLookRules(page);
    await page.evaluate((key) => localStorage.setItem(key, 'night'), THEME_STORAGE_KEY);
    await page.reload();
    await expect(title).toBeVisible();
    await expectLookRules(page);
    await page.setViewportSize({ width: 320, height: 800 });
    await page.goto('/de/c/partners');
    await expect(title).toBeVisible();
    await expectNoOverlaps(page, 'the page in German at 320 px');
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth),
    ).toBeLessThanOrEqual(0);
  });

  test('About us opens from the footer, names the product and ends with a button to Contact us', async ({
    page,
  }) => {
    await openHomeInEnglish(page);
    await page.getByRole('contentinfo').getByRole('link', { name: 'About us' }).click();
    await expect(page).toHaveURL(/\/c\/about$/);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Every story starts tangled.' }),
    ).toBeVisible();
    // The stored {{productName}} token is filled in, never shown as it is stored.
    await expect(page.getByRole('main')).not.toContainText('{{productName}}');
    // The email button names the address in plain words, never as a Markdown link (ABOUT-5).
    const emailButton = page.getByRole('main').getByRole('link', { name: /^Write to / });
    await expect(emailButton).toHaveAttribute('href', /^mailto:[^\]()]+$/);
    await expect(emailButton).not.toContainText('mailto:');
    await page.getByRole('main').getByRole('link', { name: 'Contact us' }).click();
    await expect(page).toHaveURL(/\/contact$/);
  });

  test('on the Romanian About page the Contact links open the Romanian form', async ({
    browser,
  }) => {
    // S1-E11-86: the browser reads English and no language was picked, as Anna found it.
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    for (const part of ['main', 'contentinfo'] as const) {
      await page.goto('/ro/c/about');
      const contactLink = page.getByRole(part).getByRole('link', { name: /^Contact/ });
      await expect(contactLink).toHaveAttribute('href', '/ro/contact');
      await contactLink.click();
      await expect(page).toHaveURL(/\/ro\/contact$/);
      await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    }
    await context.close();
  });

  test('the Romanian About page opens the founder’s quotation with the Romanian mark', async ({
    page,
  }) => {
    await page.goto('/ro/c/about');
    const quotation = page.getByRole('heading', { level: 2, name: /Am început să scriu/ });
    await expect(quotation).toHaveText(/^„.+”$/);
  });

  for (const address of ['/c/about', '/ro/c/about']) {
    test(`the founder's photo sits in the middle of its box on phones and tablets at ${address}`, async ({
      page,
    }) => {
      // S1-E11-89: from about 416 px the photo stood at the left with empty room beside it.
      await page.goto(address);
      const photo = page.getByRole('main').locator('img[src="/about/robert.webp"]');
      for (const width of [320, 430, 600, 768, 1023]) {
        await page.setViewportSize({ width, height: 900 });
        const room = await photo.evaluate((element) => {
          const box = element.parentElement?.getBoundingClientRect();
          const picture = element.getBoundingClientRect();
          if (box === undefined) throw new Error('The photo has no box around it');
          return { left: picture.left - box.left, right: box.right - picture.right };
        });
        expect(Math.abs(room.left - room.right), `${width} px wide`).toBeLessThanOrEqual(1);
      }
    });
  }

  for (const width of [320, 390]) {
    for (const address of ['/c/about', '/ro/c/about']) {
      test(`the email button stays on one line at ${address}, ${width} px`, async ({ page }) => {
        await page.setViewportSize({ width, height: 844 });
        await page.goto(address);
        const button = page.getByRole('main').locator('a[href^="mailto:"]');
        await button.scrollIntoViewIfNeeded();
        // One line: the words are no wider than the button's own room, and no word sits lower.
        const fit = await button.evaluate((element) => {
          const words = document.createRange();
          words.selectNodeContents(element);
          const tops = [...words.getClientRects()].filter(
            (box) => box.width > 0 && box.height < 30,
          );
          const box = element.getBoundingClientRect();
          return {
            isInside: tops.every((rect) => rect.left >= box.left && rect.right <= box.right),
            height: box.height,
            areWordsVisible:
              getComputedStyle(element).color !== getComputedStyle(element).backgroundColor,
            pageOverflow:
              document.documentElement.scrollWidth - document.documentElement.clientWidth,
          };
        });
        expect(fit).toEqual({
          isInside: true,
          height: 52,
          areWordsVisible: true,
          pageOverflow: 0,
        });
      });
    }
  }

  for (const view of everyView(['/c/partners', '/c/about'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
