/**
 * The footer's Language menu in a real browser (bundle NEWLOOK-2; every board's footer in the
 * website new look). It replaces FIX-3's drop-down: a small "Language" button ("Limbă" while the
 * screen is in Romanian) opens a menu that names each language in itself, the one on screen ticked.
 *
 * Who uses it: every spec that switches or checks the interface language from the footer.
 * What it calls: Playwright's page and expect.
 */
import { expect, type Page } from '@playwright/test';

/** The footer button's words in each interface language that has its own file. */
const buttonName = /^(Language|Limbă|Språk|Sprog|Sprache|Langue|Idioma|Lingua)$/;

/**
 * Opens the footer's Language menu.
 *
 * @param page - the browser page
 * @returns nothing; the menu is open afterwards
 */
async function openFooterLanguageMenu(page: Page) {
  const footer = page.getByRole('contentinfo');
  await footer.getByRole('button', { name: buttonName }).click();
}

/**
 * Picks a language from the footer's menu.
 *
 * @param page - the browser page
 * @param languageName - the language as the menu names it ("English", "Română", "Svenska")
 */
export async function chooseFooterLanguage(page: Page, languageName: string) {
  await openFooterLanguageMenu(page);
  await page.getByRole('contentinfo').getByRole('menuitemradio', { name: languageName }).click();
}

/**
 * Checks which language the footer's menu ticks, then closes the menu again.
 *
 * @param page - the browser page
 * @param languageName - the language that should be ticked
 */
export async function expectFooterLanguage(page: Page, languageName: string) {
  await openFooterLanguageMenu(page);
  await expect(
    page.getByRole('contentinfo').getByRole('menuitemradio', { name: languageName }),
  ).toHaveAttribute('aria-checked', 'true');
  await page.keyboard.press('Escape');
}

/**
 * The footer's Language button, for checks that it is on screen.
 *
 * @param page - the browser page
 * @returns the button's locator
 */
export function footerLanguageButton(page: Page) {
  return page.getByRole('contentinfo').getByRole('button', { name: buttonName });
}
