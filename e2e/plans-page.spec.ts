/**
 * The Plans page at /c/plans and the offer banner for visitors in a real browser (bundle PLANS-1,
 * boards A10b and A10c of the website new look, canvas V61, V64, V67, V68 and V78).
 *
 * What it proves:
 * - /c/plans shows the three plan cards (Free, Pro, Premium) with the Premium card standing out,
 *   then "Plans side by side": three plan columns, three groups and fifteen feature rows, a grey
 *   cross read out as "Not included", and the Story Atlas row's "i" tip;
 * - a visitor sees the offer banner above the top bar with "See plans" leading to /c/plans, and
 *   its × hides it on this device;
 * - a signed-in member never sees the banner;
 * - the page has no serious axe issue and nothing scrolls sideways at 390, 768 and 1440 px, and
 *   the banner none at phone and desktop width, by day and at night.
 * The line formats and the publish checks are in src/features/landing-pages/lib/planBlocks.test.ts
 * and supabase/tests/database/522-plans-page-offer-banner.test.sql.
 * Test data: the page and the banner's lines come from the migration. The seed keeps the
 * offer_banner switch off for the older tests; this spec switches it on and puts it back.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The English banner line the migration seeds. */
const bannerLine = 'Join by 31 January 2027: Pro free for 12 months once plans open.';

/** Switches the offer banner on or off for every visitor. */
function switchOfferBanner(isOn: boolean) {
  runSql(`update public.feature_flags set is_enabled = ${isOn} where key = 'offer_banner';`);
}

/** The banner, by its name in English or Romanian (a member's account language may be either). */
function offerBanner(page: Page) {
  return page.getByRole('region', { name: /^(Offer|Ofertă)$/ });
}

/** Opens a page in English as a visitor whose browser already chose English. */
async function openInEnglish(page: Page, address: string) {
  await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  await page.goto(address);
}

test.describe('the Plans page (board A10b)', () => {
  test('shows the plan cards, then the plans side by side', async ({ page }) => {
    await openInEnglish(page, '/c/plans');
    await expect(
      page.getByRole('heading', { level: 1, name: /Free, Pro and Premium plans/ }),
    ).toBeVisible();
    // The cards: each plan's name is its title, its state on its own line.
    const cards = page.getByRole('heading', { level: 3 });
    await expect(cards).toHaveText(['Free', 'Pro', 'Premium']);
    const premiumCard = page
      .getByRole('listitem')
      .filter({ has: page.getByRole('heading', { level: 3, name: 'Premium' }) });
    await expect(premiumCard.getByText('Everything in Pro, plus:')).toBeVisible();
    await expect(premiumCard).toHaveClass(/border-chip-on/);
    // The table: three plans, three groups and fourteen features (Read aloud left the table in
    // LANDING-FIX-1a); no price and no Buy button.
    const table = page.getByRole('table');
    await expect(table.getByRole('columnheader')).toHaveCount(4);
    await expect(table.locator('th[scope="rowgroup"]')).toHaveText([
      'Reading',
      'Writing',
      'Readers and stats',
    ]);
    await expect(table.getByRole('row')).toHaveCount(1 + 3 + 14);
    const noAds = table.getByRole('row', { name: /No ads/ });
    await expect(noAds.getByText('Not included')).toHaveCount(2);
    await expect(page.getByRole('button', { name: /buy/i })).toHaveCount(0);
    await expect(page.getByText(/€|\$/)).toHaveCount(0);
    // The Story Atlas row's tip opens on focus.
    const tipButton = table.getByRole('button', { name: 'About Story Atlas' });
    await tipButton.focus();
    await expect(page.getByRole('tooltip')).toContainText('Nothing made earlier is deleted');
  });

  for (const width of [390, 768, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`has no serious axe issue at ${width} px, ${theme}`, async ({ page }) => {
        await checkScreen(page, { address: '/c/plans', width, theme, language: 'en' }, async () => {
          await expect(page.getByRole('table')).toBeVisible();
        });
      });
    }
  }
});

test.describe('the offer banner for visitors (board A10c)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => switchOfferBanner(true));
  test.afterAll(() => switchOfferBanner(false));

  test('a visitor sees it above the top bar and See plans opens the Plans page', async ({
    page,
  }) => {
    await openInEnglish(page, '/discover');
    const banner = offerBanner(page);
    await expect(banner).toContainText(bannerLine);
    await banner.getByRole('link', { name: 'See plans' }).click();
    await expect(page).toHaveURL(/\/c\/plans$/);
    // The × hides it on this device.
    await offerBanner(page).getByRole('button', { name: 'Hide this notice' }).click();
    await expect(offerBanner(page)).toBeHidden();
    await page.reload();
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(offerBanner(page)).toBeHidden();
  });

  test('a signed-in member never sees it', async ({ browser }) => {
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    await openInEnglish(page, '/c/plans');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForTimeout(600);
    await expect(offerBanner(page)).toHaveCount(0);
    await context.close();
  });

  for (const width of [390, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`the banner has no serious axe issue at ${width} px, ${theme}`, async ({ page }) => {
        await checkScreen(
          page,
          { address: '/discover', width, theme, language: 'en' },
          async () => {
            await expect(offerBanner(page)).toBeVisible({ timeout: 15_000 });
          },
        );
      });
    }
  }
});
