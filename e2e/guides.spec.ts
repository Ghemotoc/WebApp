/**
 * The writing guides' public pages in a real browser (stories GUIDES-2, GUIDES-3 and GUIDES-6;
 * boards A11 to A15).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a signed-out visitor reads a guide at /ro/en/guides/start/how-to-start-a-story with its byline,
 *   steps, classic example, Try it, Next and the sign-up band, and the first HTML carries the
 *   search title (brand last), the canonical address, hreflang and the Article data;
 * - the Guides home, an area and the author page show, and an unknown guide says it isn't here;
 * - a first-story help page's old address forwards with a 301 to the Start guide it became
 *   (GUIDES-6 criterion 1);
 * - a guide's page asks for that guide and for cards, never for every guide in full, and a card asks
 *   for its guide a moment before it opens (S1-E5-42);
 * - every Guides page passes axe and doesn't scroll sideways at 390, 768 and 1440 px, by day and
 *   at night, and keeps the look rules.
 * "How to start a story" gets a new text on 8 January 2027 (S1-E11-65), so the first test and the
 * search title accept the text of either day.
 * Test data: the launch guides, areas and author the migration guides6_launch_guides publishes;
 * nothing is added or removed here.
 */
import { expect, test } from './support/test';

import { checkScreen, screenWidths } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';

const guideAddress = '/guides/start/how-to-start-a-story';
const guidePages = [guideAddress, '/guides', '/guides/start', '/guides/authors/robert'];

test.describe('Writing guides (GUIDES-2, GUIDES-3, GUIDES-6)', () => {
  // English pages at their plain addresses: an English browser stays there (LANG-3).
  test.use({ locale: 'en-GB' });

  test('a visitor reads a guide with its byline, steps, Try it, Next and the sign-up band', async ({
    page,
  }) => {
    await page.goto(guideAddress);
    await expect(
      page.getByRole('heading', { level: 1, name: 'How to start a story' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Robert' })).toHaveAttribute(
      'href',
      '/guides/authors/robert',
    );
    await expect(
      page.getByRole('heading', {
        level: 2,
        name: /^(Start when something changes\.|Take a famous opening apart: Jane Eyre)$/,
      }),
    ).toBeVisible();
    await expect(page.getByRole('complementary', { name: 'Classic example' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Join to try it' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Finding a story idea' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Write the next chapter here' })).toBeVisible();
  });

  test('a guide’s page loads that guide alone, and a card asks for its guide early (S1-E5-42)', async ({
    page,
  }) => {
    // Step 1: remember what the page asks the database for guides.
    const asked: string[] = [];
    page.on('request', (request) => {
      const [, name] =
        /\/rpc\/(guide_cards|guide_by_address|website_content)$/.exec(request.url()) ?? [];
      if (name === undefined) return;
      const body = request.postDataJSON() as { wanted_kind?: string; guide_address?: string };
      asked.push([name, body.guide_address ?? body.wanted_kind].filter(Boolean).join(' '));
    });
    await page.goto(guideAddress);
    const nextGuide = page.getByRole('link', { name: 'Finding a story idea' });
    await expect(nextGuide).toBeVisible();
    // Step 2: this guide and the cards, and no list of whole guides.
    expect(asked).toContain('guide_by_address how-to-start-a-story');
    expect(asked).toContain('guide_cards');
    expect(asked).not.toContain('website_content guide');
    expect(asked.filter((name) => name.startsWith('guide_by_address'))).toHaveLength(1);
    // Step 3: the keyboard reaches a card, and its guide is asked for; opening it asks nothing more.
    await nextGuide.focus();
    const early = 'guide_by_address finding-a-story-idea';
    await expect.poll(() => asked).toContain(early);
    await nextGuide.press('Enter');
    await expect(
      page.getByRole('heading', { level: 1, name: 'Finding a story idea' }),
    ).toBeVisible();
    expect(asked.filter((name) => name === early)).toHaveLength(1);
  });

  test('the first HTML carries the search title, canonical, hreflang and Article data', async ({
    request,
  }) => {
    const html = await (await request.get(guideAddress)).text();
    // The seeded guide has a search title, and staff's search title wins in the tab (S1-E11-37).
    // The first one is past 60 characters, so the site's name stays off (SEO-FIX-4, fitSearchTitle).
    expect(html).toMatch(
      /<title[^>]*>How to start a story: (5 steps for a first page readers keep reading<\/title>|examples and a weak opening fixed)/,
    );
    expect(html).toContain(`<link rel="canonical" href="`);
    expect(html).toContain(`${guideAddress}">`);
    expect(html).toContain('hreflang="ro"');
    expect(html).toContain('"@type":"Article"');
    expect(html).toContain('"@type":"BreadcrumbList"');
    expect(html).not.toContain('noindex');
  });

  test('the Guides home, the area and the author page show; an unknown guide isn’t here', async ({
    page,
  }) => {
    await page.goto('/guides');
    await expect(page.getByRole('heading', { level: 1, name: 'Writing guides' })).toBeVisible();
    await expect(page.getByRole('heading', { level: 2, name: 'Start here' })).toBeVisible();
    await page.goto('/guides/start');
    await expect(page.getByRole('heading', { level: 1, name: 'Start' })).toBeVisible();
    await expect(page.getByText('First steps').first()).toBeVisible();
    await page.goto('/guides/authors/robert');
    await expect(page.getByRole('heading', { level: 1, name: 'Robert' })).toBeVisible();
    await page.goto('/guides/start/no-such-guide');
    await expect(page.getByRole('heading', { name: 'This guide isn’t here' })).toBeVisible();
  });

  test('a guide area at /ro has its whole tab title in Romanian (S1-E11-61, S1-E18-17)', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'ro-RO' });
    const page = await context.newPage();
    await page.goto('/ro/guides/characters');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page).toHaveTitle(/^Personaje · Ghiduri de scris/);
    await context.close();
  });

  test('a first-story help page’s old address forwards with a 301 to its Start guide', async ({
    page,
    request,
  }) => {
    // Step 1: the server answers the old address with a permanent forward, at the same place.
    const answer = await request.get('/help/first-story-1-first-chapter', {
      maxRedirects: 0,
    });
    expect(answer.status()).toBe(301);
    expect(answer.headers()['location']).toBe('/guides/start/your-first-chapter');
    // Step 2: a visitor following the older address lands on the guide, with its Romanian text
    // kept for a Romanian reader.
    await page.goto('/ro/help/first-story-1-first-chapter');
    await expect(page).toHaveURL(/\/ro\/guides\/start\/your-first-chapter$/);
    await expect(
      page.getByRole('heading', {
        level: 1,
        name: 'Cum scrii primul capitol al unui roman sau al unei povești mai lungi',
      }),
    ).toBeVisible();
  });

  test('the short show-then-tell guide forwards with a 301 to the full guide (S1-E11-69)', async ({
    page,
    request,
  }) => {
    // Step 1: the guide's old address and its older Help address each answer with one forward.
    for (const oldAddress of [
      '/guides/start/show-then-tell',
      '/help/first-story-2-show-then-tell',
    ]) {
      const answer = await request.get(oldAddress, { maxRedirects: 0 });
      expect(answer.status()).toBe(301);
      expect(answer.headers()['location']).toBe('/guides/scenes-and-structure/show-and-tell');
    }
    // Step 2: a visitor who follows the old address reads the full guide.
    await page.goto('/guides/start/show-then-tell');
    await expect(page).toHaveURL(/\/guides\/scenes-and-structure\/show-and-tell$/);
    await expect(page.getByRole('heading', { level: 1, name: /^Show, don/ })).toBeVisible();
  });

  for (const address of guidePages) {
    for (const width of screenWidths) {
      test(`${address} at ${width} px passes axe and fits, by day and at night`, async ({
        browser,
      }) => {
        for (const theme of ['light', 'night'] as const) {
          const context = await browser.newContext();
          const page = await context.newPage();
          await checkScreen(page, { address, width, theme, language: 'en' });
          await context.close();
        }
      });
    }
  }

  test('the Guides pages keep the look rules', async ({ page }) => {
    for (const address of guidePages) {
      await page.goto(address);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await test.step(address, () => expectLookRules(page));
    }
  });
});
