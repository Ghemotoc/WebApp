/**
 * Ad slots in a real browser (bundle SPONSORS, part a1; story S1-E12-01; who sees them and where
 * from bundle G7e).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a visitor who isn't signed in sees the ads too, on every page with slots (ADS; Robert,
 *   2 Dec 2026, replacing G7e's "no ads for visitors");
 * - a signed-in reader sees one of our own ads, with no label above its heading (S1-E20-21), on the story page and two
 *   wide banners on Read (board A04), and "Why this ad?" opens by keyboard and says nothing about the reader was used;
 * - a story shared only with a class shows no ad at all (Q70);
 * - every other public page has its slots at 1440 px: Search (wide and portrait), Together (the
 *   side box, and a wide banner too once a forum is busy, S1-E20-03), a public space, a writer profile, the teaser, the classics list (wide) and a
 *   See all list (wide), never more than two kinds on one page (SPONSORS-a2);
 * - the Writers' hub shows its side box from 1200 px and a wide banner below 1200 px (board A03);
 * - where a See all list's banner sits among the stories is proven in list-banner.spec.ts;
 * - the story page with its ad passes axe and doesn't scroll sideways at 390, 768 and 1440 px, in
 *   light and night mode and in both languages (CLAUDE.md rule 21).
 * Test data: seed personas and the seed story statia-meteo-seed01, with one published chapter
 * made here so readers can open it; the chapter is removed and the class-only switch put back
 * afterwards. Pages are opened signed in as the teacher persona, a reader who isn't the writer.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { rememberAdReaderLanguage, signInAdReader } from './support/adReader';
import { runSql } from './support/database';
import { addEnoughStories, removeEnoughStories } from './support/enoughStories';
import { signInPersona, useSessionInBrowser } from './support/personas';

/** The seed story's public page. */
const storyAddress = '/s/statia-meteo-seed01';

/** Removes the chapter this spec made and puts the story back as it was (the seed has no date). */
const cleanUpSql = `
  delete from public.chapters where code = 'adse2e01';
  update public.stories set class_only = false, first_published_at = null
  where slug = 'statia-meteo-seed01';`;

/**
 * One published chapter, so the seed story is public. The
 * story gets the date publishing gives it, which also makes its writer new and rising (board A04).
 */
const setUpSql = `
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'adse2e01',
    1, 'Unu', 'x', 1, 'published', 'Unu', 'Text.', 800, now());
  update public.stories set first_published_at = now() where slug = 'statia-meteo-seed01';`;

/** The start of every title that fillAForum() writes, so that they can be found again. */
const busyThreadTitle = 'Busy forum e2e ads';

/** Removes the threads of fillAForum(). Their posts go with them. */
function emptyTheForum(): void {
  runSql(`delete from public.forum_threads where title like '${busyThreadTitle}%';`);
}

/** Gives one forum the five threads from which Together counts as busy (S1-E20-03). */
function fillAForum(): void {
  runSql(`with threads as (
      insert into public.forum_threads (user_id, forum_id, title, last_post_number)
      select profiles.id, forums.id, '${busyThreadTitle} ' || number, 1
      from public.forums, public.profiles, generate_series(1, 5) as number
      where forums.slug = 'first-chapters' and profiles.handle = 'teacher'
      returning id, user_id)
    insert into public.forum_posts (user_id, thread_id, post_number, body)
    select user_id, id, 1, 'Hello.' from threads;`);
}

/** Opens an address in English, signed out. */
async function openInEnglish(page: Page, address: string): Promise<void> {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(address);
}

/** Signs a reader in, for the checks that need a member. */
async function signInReader(page: Page, language: 'en' | 'ro' = 'en'): Promise<void> {
  await signInAdReader(page.context(), language);
}

/**
 * The pages a visitor might land on, each of which has ad slots. The See all list filters to
 * Romanian, the seed story's language: a visitor reads in the interface's language (English), so
 * the unfiltered list would be empty, and an empty list draws no banner.
 */
const visitorPages = [
  storyAddress,
  '/discover',
  '/s/statia-meteo-seed01/adse2e01',
  '/discover/all/new?language=ro',
];

test.describe('Ad slots', () => {
  let putLanguageBack: () => void = () => undefined;
  test.beforeAll(() => {
    runSql(`${cleanUpSql}${setUpSql}`);
    putLanguageBack = rememberAdReaderLanguage();
  });
  test.afterAll(() => {
    removeEnoughStories();
    emptyTheForum();
    runSql(cleanUpSql);
    putLanguageBack();
  });

  test('a visitor who isn’t signed in sees an ad on every page with slots', async ({ page }) => {
    for (const address of visitorPages) {
      await openInEnglish(page, address);
      await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
      await expect(page.locator('[data-ad]').first()).toBeVisible();
    }
  });

  test('a signed-in reader sees our own ad on the story page and can ask why', async ({ page }) => {
    await signInReader(page);
    await openInEnglish(page, storyAddress);
    const ad = page.getByRole('complementary', { name: 'Advertisement' });
    await expect(ad).toBeVisible();
    await expect(ad.getByRole('button', { name: 'Why this ad?' })).toBeVisible();
    await expect(ad.getByText('Ad', { exact: true })).toHaveCount(0);
    // "Why this ad?" opens by keyboard and promises nothing about the reader is used.
    const why = ad.getByRole('button', { name: 'Why this ad?' });
    await why.focus();
    await page.keyboard.press('Enter');
    await expect(why).toHaveAttribute('aria-expanded', 'true');
    await expect(ad.getByText(/Ads are never personalized, for anyone/)).toBeVisible();
  });

  test('Read shows a wide banner after the first row and a second one lower down', async ({
    page,
  }) => {
    // Board A04 (user story 1.4, NEWLOOK-4): the second banner sits between two rows, after the
    // third of the board's rows (following, popular, classics, writers, categories), so it is
    // never next to the first. The rows follow the reader's languages (MARKETS-2c) and the seed
    // story is Romanian, so this reader reads Romanian (the interface stays English). A row needs
    // five stories to show (S1-E5-24).
    addEnoughStories({ language: 'ro' });
    await signInReader(page, 'ro');
    await openInEnglish(page, '/discover');
    const banners = page.locator('[data-ad="wide"]');
    await expect(banners).toHaveCount(2);
    const firstTop = await banners.nth(0).evaluate((ad) => ad.getBoundingClientRect().top);
    const secondTop = await banners.nth(1).evaluate((ad) => ad.getBoundingClientRect().top);
    expect(secondTop - firstTop).toBeGreaterThan(400);
    removeEnoughStories();
  });

  test('a story shared only with a class shows no ad', async ({ page }) => {
    runSql(`update public.stories set class_only = true where slug = 'statia-meteo-seed01';`);
    // The writer still sees their class-only story's page, with no slot on it.
    await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
    await openInEnglish(page, storyAddress);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForTimeout(800);
    await expect(page.locator('[data-ad]')).toHaveCount(0);
    runSql(`update public.stories set class_only = false where slug = 'statia-meteo-seed01';`);
  });

  test('the Writers’ hub shows its side box from 1200 px and a wide banner below that', async ({
    page,
  }) => {
    // Board A03 (user story 1.3): one advert on the hub, drawn where the board draws it. From
    // 1200 px it is the side box under the writer of the week (slot hub_side); below 1200 px side
    // boxes are not drawn, so a banner sits between the contests and the learning path instead
    // (slot hub_wide). A member sees one of the two, never both.
    await page.setViewportSize({ width: 1440, height: 900 });
    await signInReader(page);
    await openInEnglish(page, '/hub');
    await expect(page.locator('[data-ad="side_box"]')).toBeVisible();
    await expect(page.locator('[data-ad="wide"]')).toBeHidden();
    await page.setViewportSize({ width: 1024, height: 900 });
    await expect(page.locator('[data-ad="wide"]')).toBeVisible();
    await expect(page.locator('[data-ad="side_box"]')).toBeHidden();
  });

  /** Each public page of part a2, with the slot shapes it shows at 1440 px. */
  const pagesAndShapes: [string, string[]][] = [
    // Search shows no banner between results, only its one side box (user story 1.8; Robert,
    // 20 Nov 2026, 17:43).
    ['/search?q=meteo', ['portrait']],
    // While the forums are young, Together has its side box only (S1-E20-03); the busy page has a
    // test of its own below.
    ['/forums', ['side_box']],
    ['/spaces/fantasy-writers-circle', ['wide']],
    ['/u/adult_writer', ['wide']],
    ['/s/statia-meteo-seed01/adse2e01', ['wide']],
    ['/discover/all/classics', ['wide']],
    // Every language: the list otherwise follows the reader's languages (MARKETS-2c), and the
    // seeded new stories are Romanian while this reader reads English. The list's ad is a banner
    // across the grid since user stories 1.5 and 1.9 (boards A05 and A09).
    ['/discover/all/new?language=any', ['wide']],
  ];
  for (const [address, shapes] of pagesAndShapes) {
    test(`${address} shows ${shapes.join(' and ')} at 1440 px`, async ({ page }) => {
      await page.setViewportSize({ width: 1440, height: 900 });
      await signInReader(page);
      await openInEnglish(page, address);
      for (const shape of shapes) {
        await expect(page.locator(`[data-ad="${shape}"]`).first()).toBeVisible();
      }
      // Never more than two kinds of slot on a page (decided 17 Oct 2026, 11:53); a long grid
      // shows its one slot again every 10 stories (G7e).
      const kinds = await page
        .locator('[data-ad]')
        .evaluateAll((ads) => ads.map((ad) => ad.getAttribute('data-ad')));
      expect(new Set(kinds).size).toBeLessThanOrEqual(2);
    });
  }

  test('Together shows its wide banner once a forum has five threads', async ({ page }) => {
    // Young: three ways to start and short forum rows, with no banner between them.
    await page.setViewportSize({ width: 1440, height: 900 });
    await signInReader(page);
    await openInEnglish(page, '/forums');
    await expect(page.locator('[data-ad="side_box"]')).toBeVisible();
    await expect(page.locator('[data-ad="wide"]')).toHaveCount(0);
    // Busy: the forums with their counts, and the banner after the first group.
    fillAForum();
    await page.reload();
    await expect(page.locator('[data-ad="wide"]')).toBeVisible();
    await expect(page.locator('[data-ad="side_box"]')).toBeVisible();
    emptyTheForum();
  });

  for (const view of everyView([storyAddress])) {
    test(`the story page with its ad passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await signInReader(page, view.language);
      await checkScreen(page, view);
      await expect(page.locator('[data-ad]').first()).toBeVisible();
    });
  }
});
