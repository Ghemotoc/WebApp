/**
 * The header's way in for a visitor.
 *
 * What it proves, at 390, 768 and 1440 px, in English and Romanian:
 * - under 1024 px the phone header shows one "Get in" ("Intră") button (bundle GETIN-1; Robert,
 *   13 Nov 2026);
 * - from 1024 px the website top bar shows "Log in" and "Join free" instead, as quiet buttons
 *   (NEWLOOK-2, board A02 of the website new look);
 * - the button sits on one row with the logo and nothing scrolls sideways (CLAUDE.md rule 21);
 * - "Get in" opens the log-in page, where "Join for free" under the form leads to sign-up.
 * Test data: the home page as a visitor; nothing is changed.
 */
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY, screenWidths } from './support/accessibility';

/** The phone header's button in each interface language. */
const getInName = { en: 'Get in', ro: 'Intră' } as const;

/** The top bar's two links in each interface language (NEWLOOK-2). */
const barNames = {
  en: { logIn: 'Log in', joinFree: 'Join free' },
  ro: { logIn: 'Conectează-te', joinFree: 'Înscrie-te gratuit' },
} as const;

/**
 * The header's way in: "Log in" on the website top bar from 1024 px, "Get in" on the phone header.
 *
 * @param language - the interface language
 * @param isWide - whether the window is 1024 px or wider
 * @returns the link's name
 */
function wayInName(language: 'en' | 'ro', isWide: boolean): string {
  if (isWide) return barNames[language].logIn;
  return getInName[language];
}

/**
 * The vertical middle of a box on screen.
 *
 * @param box - Playwright's bounding box, or null when the element is not drawn
 * @returns the middle's distance from the top of the page, in pixels
 */
function middleOf(box: { y: number; height: number } | null): number {
  if (box === null) return 0;
  return box.y + box.height / 2;
}

for (const width of screenWidths) {
  for (const language of ['en', 'ro'] as const) {
    test(`at ${String(width)} px in ${language} the header has its way in on one row with the logo`, async ({
      page,
    }) => {
      // Step 1: open the home page as a visitor, at this width and in this language.
      await page.setViewportSize({ width, height: 800 });
      await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
        LANGUAGE_STORAGE_KEY,
        language,
      ] as const);
      await page.goto('/');
      const header = page.getByRole('banner');
      const isWide = width >= 1024;
      const getIn = header.getByRole('link', { name: wayInName(language, isWide), exact: true });
      await expect(getIn).toBeVisible();

      // Step 2: a phone has the one way in; a computer has Log in and Join free.
      await expect(header.locator('a[href="/sign-in"]')).toHaveCount(1);
      await expect(
        header.getByRole('link', { name: barNames[language].joinFree, exact: true }),
      ).toHaveCount(isWide ? 1 : 0);

      // Step 3: it shares a row with the logo, and the page doesn't scroll sideways.
      const logo = await header.getByRole('link').first().boundingBox();
      const button = await getIn.boundingBox();
      expect(Math.abs(middleOf(logo) - middleOf(button))).toBeLessThan(8);
      const sideways = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(sideways).toBeLessThanOrEqual(0);
    });
  }
}

test('"Get in" opens log-in, and sign-up is one line under the form', async ({ page }) => {
  // Step 1: a visitor on a phone presses "Get in".
  await page.setViewportSize({ width: 390, height: 800 });
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto('/');
  await page.getByRole('banner').getByRole('link', { name: 'Get in', exact: true }).click();

  // Step 2: log-in comes first.
  await expect(page).toHaveURL(/\/sign-in$/);
  await expect(page.getByRole('button', { name: 'Log in', exact: true })).toBeVisible();

  // Step 3: a person without an account finds sign-up under the form.
  await expect(page.getByRole('main').getByRole('link', { name: 'Join for free' })).toHaveAttribute(
    'href',
    '/sign-up',
  );
});
