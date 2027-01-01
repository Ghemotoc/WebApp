/**
 * The Plans page at /c/plans and the offer banner for visitors in a real browser (bundle PLANS-1;
 * the page redrawn in S1-E20-14; the banner is board A10c of the website new look, canvas V64).
 *
 * What it proves:
 * - /c/plans opens with the early member offer in a white card, shows the three plan cards, then
 *   "Compare the plans": three plan columns, three groups and twelve feature rows, a grey cross
 *   read out as "Not included", then the questions and the closing box;
 * - under 768 px the table never scrolls sideways: each value stands under its plan's name, and it
 *   is still a table with column and row names for screen readers;
 * - from 1 February 2027 the offer card is gone;
 * - a visitor sees the offer banner above the top bar with "See plans" leading to /c/plans, and
 *   its × hides it on this device;
 * - a signed-in member never sees the banner;
 * - the page has no serious axe issue and nothing scrolls sideways at 390, 768 and 1440 px, and
 *   the banner none at phone and desktop width, by day and at night.
 * The line formats and the publish checks are in src/features/landing-pages/lib/planBlocks.test.ts
 * and supabase/tests/database/522-plans-page-offer-banner.test.sql.
 * Test data: the page and the banner's lines come from the migration. For the later version the spec
 * moves its start date to today and puts it back. The seed keeps the
 * offer_banner switch off for the older tests; this spec switches it on and puts it back.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The English banner line the migration seeds. */
const bannerLine = 'Join by 31 January 2027: Pro free for 12 months once plans open.';

/**
 * Switches the offer banner on for every visitor, with a line that ends tomorrow, so the test reads
 * the same after the offer's last day.
 *
 * @returns switches the banner off and puts the line's own end back
 */
function showOfferBanner(): () => void {
  const endsAt = runSql(`
    select ends_at from public.join_prompt_promotions
    where placement = 'offer_banner' and language_code = 'en';`).trim();
  const setEnd = (moment: string) =>
    runSql(`update public.join_prompt_promotions set ends_at = ${moment}
      where placement = 'offer_banner';`);
  setEnd(`now() + interval '1 day'`);
  runSql(`update public.feature_flags set is_enabled = true where key = 'offer_banner';`);
  return () => {
    runSql(`update public.feature_flags set is_enabled = false where key = 'offer_banner';`);
    setEnd(`'${endsAt}'`);
  };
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

/** The sentence in the offer card, as a screen reader reads it. */
const offerCardLine =
  'Join by 31 January 2027 and get Pro free for 12 months, starting the day plans open.';

/**
 * Makes one of the page's two versions the one that shows, whatever today's date is.
 *
 * @param hasOffer - true for the version with the offer card, false for the one after it
 * @returns puts the version's own dates back
 */
function showPlansVersion(hasOffer: boolean): () => void {
  const [versionId, startDay, publishedAt] = runSql(`
    select versions.id, versions.show_from, versions.published_at
    from public.landing_page_versions as versions
    join public.landing_pages as pages on pages.id = versions.page_id
    where pages.slug = 'plans' and versions.status = 'published'
      and versions.content #>> '{blocks,0,showcase}' = 'words_card'
      and (versions.content #>> '{blocks,0,en,showcase_text}' is not null) = ${hasOffer}
    order by versions.published_at desc limit 1;`).split('|');
  runSql(`update public.landing_page_versions
    set show_from = public.romania_today(), published_at = clock_timestamp()
    where id = '${versionId}';`);
  return () => {
    runSql(`update public.landing_page_versions
      set show_from = '${startDay}', published_at = '${publishedAt}' where id = '${versionId}';`);
  };
}

test.describe('the Plans page (S1-E20-14)', () => {
  test('shows the plan cards, the comparison, the questions and the closing box', async ({
    page,
  }) => {
    await openInEnglish(page, '/c/plans');
    await expect(
      page.getByRole('heading', { level: 1, name: 'Free, Pro and Premium plans' }),
    ).toBeVisible();
    await expect(page.getByRole('main').getByRole('heading', { level: 2 })).toHaveText([
      'What’s in each plan',
      'Compare the plans',
      'Questions about plans',
      'Join now, decide later',
    ]);
    // The cards: each plan's name is its title, its state on its own line.
    await expect(page.getByRole('main').getByRole('heading', { level: 3 })).toHaveText([
      'Free',
      'Pro',
      'Premium',
    ]);
    const premiumCard = page
      .getByRole('listitem')
      .filter({ has: page.getByRole('heading', { level: 3, name: 'Premium' }) });
    await expect(premiumCard.getByText('Everything in Pro, plus')).toBeVisible();
    // The line above the table: the limits hold once plans open, not today (Laura, 1 Jan 2027).
    await expect(page.getByText('From the day plans open', { exact: true })).toBeVisible();
    // The table: three plans, three groups and twelve features; no price and no Buy button.
    const table = page.getByRole('table', { name: 'Compare the plans' });
    await expect(table.getByRole('columnheader')).toHaveCount(4);
    await expect(table.locator('th[scope="rowgroup"]')).toHaveText([
      'Reading',
      'Writing',
      'Readers and stats',
    ]);
    await expect(table.getByRole('row')).toHaveCount(1 + 3 + 12);
    const download = table.getByRole('row', { name: /Download the stats/ });
    await expect(download.getByText('Not included')).toHaveCount(2);
    await expect(page.getByRole('button', { name: /buy/i })).toHaveCount(0);
    await expect(page.getByText(/€|\$/)).toHaveCount(0);
    await expect(page.getByRole('main').getByRole('link', { name: 'Start a story' })).toBeVisible();
  });

  test('puts each value under its plan on a phone and is still a table', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await openInEnglish(page, '/c/plans');
    const table = page.getByRole('table', { name: 'Compare the plans' });
    const shelves = table.getByRole('row', { name: /Bookshelves/ });
    const values = shelves.getByRole('cell');
    await expect(values).toHaveCount(3);
    await expect(table.getByRole('columnheader', { name: 'Premium' })).toHaveCount(1);
    // The feature's name is above the values, and the three values share one line.
    const name = await shelves.getByRole('rowheader').boundingBox();
    const free = await values.first().boundingBox();
    const premium = await values.last().boundingBox();
    expect(free?.y).toBeGreaterThanOrEqual((name?.y ?? 0) + (name?.height ?? 0) - 1);
    expect(premium?.y).toBe(free?.y);
    await expect(values.last()).toContainText('PremiumNo limit');
    // Nothing is wider than the screen.
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBe(0);
  });

  for (const hasOffer of [true, false]) {
    const title = hasOffer
      ? 'names the early member offer in a card through 31 January 2027'
      : 'has no offer card from 1 February 2027';
    test(title, async ({ page }) => {
      const putBack = showPlansVersion(hasOffer);
      try {
        await openInEnglish(page, '/c/plans');
        await expect(page.getByRole('table')).toBeVisible();
        await expect(page.getByText(offerCardLine)).toHaveCount(hasOffer ? 1 : 0);
        await page.getByText('What happens when plans open?').click();
        const answer = hasOffer ? 'If you join by 31 January' : 'If you joined by 31 January';
        await expect(page.getByText(answer)).toBeVisible();
      } finally {
        putBack();
      }
    });
  }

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
  let putBack = () => {};
  test.beforeAll(() => {
    putBack = showOfferBanner();
  });
  test.afterAll(() => putBack());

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
