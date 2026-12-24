/**
 * The site with every released language open, in a real browser (story S1-E18-22).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the footer's Language menu names each open language in itself, fits at 390, 768 and 1440 px and
 *   passes axe;
 * - the help centre has an address in each language, in that language, and the English page names it as an
 *   alternate; the sitemap lists it;
 * - when an admin closes one language on Staff › Settings, its address leads to the English page and
 *   the menu no longer offers it.
 * Test data: the languages the migrations opened. The suite runs with them closed
 * (e2e/support/global-setup.ts), so this spec opens them and closes them again. The workers run one at
 * a time, so no other spec sees them open.
 */
import AxeBuilder from '@axe-core/playwright';
import type { Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY, screenWidths } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { footerLanguageButton } from './support/footerLanguage';
import { signInPersona, useSessionInBrowser } from './support/personas';
import {
  closeReleasedLanguages,
  openReleasedLanguages,
  releasedLanguages,
} from './support/releasedLanguages';
import { expect, test } from './support/test';

/** Each language in itself, as the menu writes it. */
const ownNames: Record<string, string> = {
  da: 'Dansk',
  de: 'Deutsch',
  es: 'Español',
  fr: 'Français',
  it: 'Italiano',
  nb: 'Norsk bokmål',
  pt: 'Português',
  sv: 'Svenska',
};

/** Opens the footer's Language menu on the page and returns its choices. */
async function menuChoices(page: Page) {
  await footerLanguageButton(page).click();
  return page.getByRole('contentinfo').getByRole('menuitemradio');
}

test.describe('every released language open (S1-E18-22)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => openReleasedLanguages());
  test.afterAll(() => {
    closeReleasedLanguages();
    runSql(`update public.profiles set locale = 'ro' where handle = 'admin';`);
  });

  for (const width of screenWidths) {
    test(`the menu names each language and fits at ${width} px`, async ({ page }) => {
      await page.setViewportSize({ width, height: 900 });
      // Reduce motion ends every animation at once, so axe measures the settled colours.
      await page.emulateMedia({ reducedMotion: 'reduce' });
      await page.goto('/');
      const choices = await menuChoices(page);
      await expect(choices).toHaveCount(2 + releasedLanguages().length);
      for (const code of releasedLanguages()) {
        await expect(choices.filter({ hasText: ownNames[code] })).toBeVisible();
      }
      const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(pageWidth).toBeLessThanOrEqual(width);
      await waitForAnimationsToFinish(page);
      const results = await new AxeBuilder({ page })
        .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
        .analyze();
      const serious = results.violations.filter((violation) =>
        ['serious', 'critical'].includes(violation.impact ?? ''),
      );
      expect(serious).toEqual([]);
    });
  }

  test('each language has its own help centre, named by the English one', async ({ request }) => {
    const english = await (await request.get('/help')).text();
    const sitemap = await (await request.get('/sitemaps/1.xml')).text();
    for (const code of releasedLanguages()) {
      const response = await request.get(`/${code}/help`, { maxRedirects: 0 });
      expect(response.status()).toBe(200);
      expect(await response.text()).toContain(`<html lang="${code}">`);
      expect(english).toContain(`hreflang="${code}"`);
      expect(sitemap).toContain(`/${code}/help</loc>`);
    }
  });

  test('an admin closes Swedish and its address leads to English', async ({ browser, request }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'admin';`);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('admin')).session);
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const staffPage = await context.newPage();
    await staffPage.goto('/staff/settings#markets');
    const swedish = staffPage.getByRole('listitem').filter({ hasText: 'Status of Swedish' });
    const closed = swedish.getByRole('radio', { name: 'Closed', exact: true });
    await closed.click();
    await expect(closed).toHaveAttribute('aria-checked', 'true');

    const response = await request.get('/sv/discover', { maxRedirects: 0 });
    expect(response.status()).toBe(302);
    expect(response.headers().location).toBe('/discover');
    const visitor = await (await browser.newContext({ locale: 'sv-SE' })).newPage();
    await visitor.goto('/');
    await expect(visitor.locator('html')).toHaveAttribute('lang', 'en');
    await expect((await menuChoices(visitor)).filter({ hasText: 'Svenska' })).toHaveCount(0);
  });
});
