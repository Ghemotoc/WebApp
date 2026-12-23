/**
 * The header's way in for a visitor.
 *
 * What it proves, at 390, 768 and 1440 px, in English and Romanian:
 * - under 1024 px the phone header shows one "Log in" ("Conectează-te") button (Robert, 12 Dec
 *   2026, AUDIT-2: the boards' words replace GETIN-1's "Get in");
 * - from 1024 px the website top bar shows "Log in" and "Join free" instead, as quiet buttons
 *   (NEWLOOK-2, board A02 of the website new look);
 * - the button sits on one row with the logo and nothing scrolls sideways (CLAUDE.md rule 21);
 * - the phone's "Log in" opens the log-in page, where "Join for free" under the form leads to sign-up.
 * - on a phone the log-in, sign-up and password pages have the logo alone above the card: no Back,
 *   no second "Log in", and on log-in and sign-up the card starts right under it (Robert, 22 Dec 2026).
 * Test data: the home page as a visitor; nothing is changed.
 */
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY, screenWidths } from './support/accessibility';

/** The top bar's two links in each interface language (NEWLOOK-2). */
const barNames = {
  en: { logIn: 'Log in', joinFree: 'Join free' },
  ro: { logIn: 'Conectează-te', joinFree: 'Înscrie-te gratuit' },
} as const;

/**
 * The header's way in: "Log in" at every width (on the top bar from 1024 px, on the phone header
 * below it).
 *
 * @param language - the interface language
 * @returns the link's name
 */
function wayInName(language: 'en' | 'ro'): string {
  return barNames[language].logIn;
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
      const getIn = header.getByRole('link', { name: wayInName(language), exact: true });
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

test('the phone\'s "Log in" opens log-in, and sign-up is one line under the form', async ({
  page,
}) => {
  // Step 1: a visitor on a phone presses "Log in".
  await page.setViewportSize({ width: 390, height: 800 });
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto('/');
  await page.getByRole('banner').getByRole('link', { name: 'Log in', exact: true }).click();

  // Step 2: log-in comes first.
  await expect(page).toHaveURL(/\/sign-in$/);
  await expect(page.getByRole('button', { name: 'Log in', exact: true })).toBeVisible();

  // Step 3: a person without an account finds sign-up under the form.
  await expect(page.getByRole('main').getByRole('link', { name: 'Join for free' })).toHaveAttribute(
    'href',
    '/sign-up',
  );
});

for (const address of ['/sign-in', '/sign-up', '/forgot-password']) {
  test(`on a phone ${address} has the logo alone above the page`, async ({ page }) => {
    // Step 1: open the page as a visitor on a phone.
    await page.setViewportSize({ width: 390, height: 800 });
    await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await page.goto(address);
    const card = page.getByRole('main').getByRole('region').first();
    await expect(card.getByRole('heading').first()).toBeVisible();

    // Step 2: the header holds one link, the way home, and nothing that repeats the page.
    const header = page.getByRole('banner');
    await expect(header.getByRole('link')).toHaveCount(1);
    await expect(header.getByRole('link')).toHaveAttribute('href', '/');
    await expect(header.getByRole('button')).toHaveCount(0);

    // Step 3: log-in and sign-up hide their big words on a phone, so no empty band stays above
    // the card.
    if (address === '/forgot-password') return;
    const headerBox = await header.boundingBox();
    const cardBox = await card.boundingBox();
    if (headerBox === null || cardBox === null) throw new Error('The header or card is not drawn');
    expect(cardBox.y - (headerBox.y + headerBox.height)).toBeLessThanOrEqual(32);
  });
}
