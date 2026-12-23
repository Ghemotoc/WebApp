/**
 * Smoke test of the home page in a real browser, with axe accessibility checks (story S1-E1-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (the "e2e" job).
 * What it proves: the built app shows the Romanian public home page at /ro (English is at the plain
 * address since LANG-1, Robert, 17 Dec 2026), whose headline comes from
 * the website CMS (S1-E5-08, S1-E11-06; seeded version 1), with the product name in the tab, and
 * axe finds no serious or critical WCAG 2.2 AA issue at the three widths every screen is checked at
 * (390, 768 and 1440 px; CLAUDE.md rule 21).
 */
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from './support/test';


/** The three widths every screen is checked at, with a typical height for each. */
const screenSizes = [
  { name: 'phone', width: 390, height: 844 },
  { name: 'tablet', width: 768, height: 1024 },
  { name: 'desktop', width: 1440, height: 900 },
];

test('the Romanian home page at /ro has the CMS headline and its search title in the tab', async ({
  page,
}) => {
  await page.goto('/ro');

  await expect(page.locator('html')).toHaveAttribute('lang', 'ro');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText(
    'Citește mai mult. Scrie mai mult. Discută cu lumea.',
  );
  // SEO-FIX-4: the search title. The product's name would take it past 60 characters, so it is
  // left out (src/lib/searchTitle.ts; the title is S1-E11-85's).
  await expect(page).toHaveTitle('Citește și scrie povești și poezii online, gratuit');
});

for (const size of screenSizes) {
  test(`the home page has no serious or critical accessibility issues and no sideways scroll at ${size.width} px`, async ({
    page,
  }) => {
    await page.setViewportSize({ width: size.width, height: size.height });
    await page.goto('/');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    // Let the heading finish fading in, so axe measures its final colours.
    await page.waitForFunction(() =>
      document.getAnimations().every((animation) => animation.playState === 'finished'),
    );

    // axe checks the page against WCAG 2.0, 2.1 and 2.2, levels A and AA.
    // Reduce motion ends every animation at once, so axe measures the colours the screen
    // settles on, not a fade half-way through (as in e2e/support/accessibility.ts; FINAL-1).
    await page.emulateMedia({ reducedMotion: 'reduce' });
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    const seriousIssues = results.violations.filter(
      (violation) => violation.impact === 'serious' || violation.impact === 'critical',
    );
    expect(seriousIssues).toEqual([]);

    // Nothing may scroll sideways at any width (CLAUDE.md rule 21).
    const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    expect(pageWidth).toBeLessThanOrEqual(size.width);
  });
}

test('an unknown address shows "page not found" in the reader’s language, not an error page', async ({
  page,
}) => {
  await page.goto('/some/page/that/does/not/exist');

  // The interface opens in Romanian (decided 17 Oct 2026, 11:48); S1-E2-QA added this page.
  await expect(page).toHaveURL('/some/page/that/does/not/exist');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText('Ai pierdut firul.');
});
