/**
 * A visit downloads the interface text of one language only (S1-E4-13, SPEED-3): an English reader
 * gets no Romanian text file, a switch never shows an empty text or a raw key, and a language that
 * can't download never leaves an empty page.
 *
 * What it needs: the built app (the text files have names of their own only after a build).
 */
import type { Page } from '@playwright/test';

import { chooseFooterLanguage } from './support/footerLanguage';
import { expect, test } from './support/test';

/** The home heading in each language. */
const headings = {
  ro: 'Citește mai mult. Scrie mai mult. Discută cu lumea.',
  en: 'Read more. Write more. Talk about it.',
};

/** Words only one language's common text holds, to tell which text file a download is. */
const wordsOnlyIn = { ro: 'Sari la conținut', en: 'Skip to content' };

/** Notes which languages' common text the page downloads, by reading every script it gets. */
function watchTextDownloads(page: Page): Set<string> {
  const languages = new Set<string>();
  page.on('response', async (response) => {
    if (!/\/assets\/[^/]+\.js$/.test(response.url())) return;
    const text = await response.text().catch(() => '');
    for (const [language, words] of Object.entries(wordsOnlyIn)) {
      if (text.includes(words)) languages.add(language);
    }
  });
  return languages;
}

for (const [language, browserLanguage] of [
  ['en', 'en-GB'],
  ['ro', 'ro-RO'],
] as const) {
  test.describe(`a browser set to ${browserLanguage}`, () => {
    test.use({ locale: browserLanguage });

    test('downloads that language and no other', async ({ page }) => {
      const languages = watchTextDownloads(page);
      await page.goto(language === 'ro' ? '/ro' : '/');
      await expect(page.getByRole('heading', { level: 1 })).toHaveText(headings[language]);
      await page.waitForLoadState('networkidle');

      expect([...languages]).toEqual([language]);
    });
  });
}

test.describe('an English reader', () => {
  test.use({ locale: 'en-GB' });

  test('switches to Romanian without ever seeing an empty text or a raw key', async ({ page }) => {
    const languages = watchTextDownloads(page);
    await page.goto('/');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(headings.en);
    // Slow the files of the new language down, so a gap would last long enough to be seen.
    await page.route(/\/assets\/.+\.js$/, async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 400));
      await route.continue();
    });
    // Note every text the footer shows from here on, at every change of the page.
    await page.evaluate(() => {
      const seen: string[] = [];
      Object.assign(window, { footerTexts: seen });
      const note = () => seen.push(document.querySelector('footer')?.textContent ?? '');
      new MutationObserver(note).observe(document.body, {
        childList: true,
        characterData: true,
        subtree: true,
      });
    });

    await chooseFooterLanguage(page, 'Română');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(headings.ro);

    const footerTexts = await page.evaluate(
      () => (window as unknown as { footerTexts: string[] }).footerTexts,
    );
    expect(footerTexts.length).toBeGreaterThan(0);
    // A raw key looks like "footer.language"; an empty footer has no words at all.
    expect(footerTexts.filter((text) => text.trim() === '' || /\bfooter\.\w/.test(text))).toEqual(
      [],
    );
    expect([...languages].sort()).toEqual(['en', 'ro']);
  });

  test('keeps the page in English when the connection drops before the switch', async ({
    page,
    context,
  }) => {
    await page.goto('/');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(headings.en);
    await page.waitForLoadState('networkidle');
    await context.setOffline(true);

    await chooseFooterLanguage(page, 'Română');

    await page.waitForTimeout(1000);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(headings.en);
    await context.setOffline(false);
  });

  test('reads the site in Romanian when only the English text cannot download', async ({
    page,
  }) => {
    // Refuse the one file that holds the English common text, whatever its built name.
    await page.route(/\/assets\/.+\.js$/, async (route) => {
      const response = await route.fetch();
      const isEnglish = (await response.text()).includes(wordsOnlyIn.en);
      await (isEnglish ? route.abort() : route.fulfill({ response }));
    });
    await page.goto('/help');
    await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
    await expect(page.locator('footer')).toBeVisible();
  });
});
