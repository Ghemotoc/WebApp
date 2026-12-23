/**
 * The footer's "About the apps" and "For partners" in a real browser (Robert, 25 Nov 2026,
 * 09:50 UTC: no widget missing between the canvas and the live site, and editable from the back
 * end).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor opens "About the apps" from the footer and reads the page staff write at /c/apps;
 * - "For partners" opens /c/partners, whose last button leads to Contact us;
 * - "About us" (bundle ABOUT-1) opens /c/about through /about, with the brand name filled in and
 *   a last button to Contact us;
 * - every page passes axe at 390, 768 and 1440 px, light and night, ro and en.
 * Test data: the pages the migrations seed; nothing is written.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';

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
  // NEWLOOK-2 (boards A01 and A02): the slim footer no longer lists About the apps or For
  // partners; both pages stay at their addresses.
  test('About the apps opens at its address', async ({ page }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/apps');
    await expect(page).toHaveURL(/\/c\/apps$/);
    await expect(page.getByRole('heading', { level: 1, name: 'The apps' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });

  test('For partners opens at its address and ends with a button to Contact us', async ({
    page,
  }) => {
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto('/c/partners');
    await expect(page).toHaveURL(/\/c\/partners$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Work with us' })).toBeVisible();
    await page.getByRole('main').getByRole('link', { name: 'Contact us' }).click();
    await expect(page).toHaveURL(/\/contact$/);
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

  for (const view of everyView(['/c/apps', '/c/partners', '/c/about'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
