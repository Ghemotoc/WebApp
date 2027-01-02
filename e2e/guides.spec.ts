/**
 * The writing guides' public pages in a real browser (stories GUIDES-2, GUIDES-3 and GUIDES-6;
 * boards A11 to A15).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a signed-out visitor reads a guide at /ro/en/guides/start/how-to-start-a-story with its byline,
 *   steps, classic example, Try it, Next and the sign-up band, and the first HTML carries the
 *   search title (brand last), the canonical address, hreflang and the Article data;
 * - the contents stay beside the steps and mark the one being read, then leave (1440 px); on a
 *   phone the bar opens them, and a picked step stops under it (S1-E11-123);
 * - the page stays whole with the text running right to left, the contents on the right;
 * - every live guide opens with its steps, its exercise and no sideways scroll at 390 px;
 * - the Guides home, an area and the author page show, and an unknown guide says it isn't here;
 * - a first-story help page's old address forwards with a 301 to the Start guide it became
 *   (GUIDES-6 criterion 1);
 * - a guide's page asks for that guide and for cards, never for every guide in full, and a card asks
 *   for its guide a moment before it opens (S1-E5-42);
 * - every Guides page passes axe and doesn't scroll sideways at 390, 768 and 1440 px, by day and
 *   at night, and keeps the look rules.
 * "How to start a story" shows its full text (S1-E11-65), open since S1-E11-124.
 * Test data: the launch guides, areas and author the migration guides6_launch_guides publishes. The
 * guide's book box shows only a book the reader can open, so one test adds a small "Jane Eyre" at
 * the address the guide links to and removes it after.
 */
import type { Locator, Page } from '@playwright/test';

import { expect, test } from './support/test';

import { checkScreen, screenWidths } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';

const guideAddress = '/guides/start/how-to-start-a-story';
const guidePages = [guideAddress, '/guides', '/guides/start', '/guides/authors/robert'];

/** The book "How to start a story" links to, and the seed's adult writer, who owns the test's copy. */
const bookSlug = 'jane-eyre-dyogyg';
const adultWriterId = '00000000-0000-4000-8000-000000000001';

/** Takes the test's book away. */
function removeBook(): void {
  runSql(`delete from public.chapters where story_id in
      (select id from public.stories where slug = '${bookSlug}');
    delete from public.stories where slug = '${bookSlug}';`);
}

/** Adds the book with one published chapter, so a visitor can open it. */
function addBook(): void {
  removeBook();
  runSql(`with book as (
      insert into public.stories (user_id, title, slug, language_code, category_id, rating,
        first_published_at, last_chapter_published_at)
      values ('${adultWriterId}', 'Jane Eyre', '${bookSlug}', 'en',
        (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now())
      returning id)
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, '${adultWriterId}', 'guidebk1', 1, 'One', 'Rain.', 1, 'published', 'One', 'Rain.', 1,
      now() from book;`);
}

/**
 * The addresses of the page's links that match a pattern, each once.
 *
 * @returns the paths, once the page has drawn its links
 */
async function linksMatching(page: Page, pattern: RegExp): Promise<string[]> {
  await expect(page.getByRole('main').getByRole('link', { name: /./ }).nth(2)).toBeVisible();
  const paths = await page
    .getByRole('main')
    .getByRole('link')
    .evaluateAll((links) =>
      links.map((link) => new URL((link as HTMLAnchorElement).href).pathname),
    );
  return [...new Set(paths)].filter((path) => pattern.test(path));
}

/** Where an element stands on the screen; a test stops when it isn't drawn. */
async function boxOf(element: Locator) {
  const box = await element.boundingBox();
  if (box === null) throw new Error('The element is not drawn.');
  return box;
}

/** Checks that the page is no wider than its window. */
async function expectNoSidewaysScroll(page: Page): Promise<void> {
  const extra = await page.evaluate(
    () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
  );
  expect(extra).toBeLessThanOrEqual(0);
}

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
      page.getByRole('heading', { level: 2, name: 'Take a famous opening apart: Jane Eyre' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Join to try it' })).toBeVisible();
    await expect(
      page.getByRole('link', { name: 'How to come up with a story idea' }),
    ).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Write the next chapter here' })).toBeVisible();
  });

  test('the book box shows a book the visitor can open, and nothing when it is not there (S1-E11-123)', async ({
    page,
  }) => {
    const box = page.getByRole('complementary', { name: 'Classic example' });
    // Step 1: with the book on the site, the box names it and its button opens it.
    addBook();
    try {
      await page.goto(guideAddress);
      await expect(box.getByRole('heading', { level: 2 })).toContainText('Jane Eyre');
      await expect(box.getByRole('link')).toHaveAttribute('href', `/s/${bookSlug}`);
    } finally {
      removeBook();
    }
    // Step 2: without it there is no box, and the guide still ends with its exercise.
    await page.goto(guideAddress);
    await expect(page.getByRole('link', { name: 'Join to try it' })).toBeVisible();
    await expect(box).toHaveCount(0);
  });

  test('the contents stay beside the steps, mark the one being read and leave with the last (S1-E11-123)', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(guideAddress);
    const contents = page.getByRole('navigation', { name: 'In this guide' });
    const steps = page.getByRole('list', { name: 'Steps' }).locator(':scope > li');
    // Step 1: a press on step 4 goes there; the contents are still in sight and mark it.
    const fourth = contents.getByRole('link').nth(3);
    await fourth.click();
    await expect(steps.nth(3)).toBeInViewport();
    await expect(contents).toBeInViewport({ ratio: 1 });
    await expect(contents.locator('[aria-current="true"]')).toHaveCount(1);
    await expect(fourth).toHaveAttribute('aria-current', 'true');
    // Step 2: at the exercise the contents are gone and it has the page's whole width.
    const exercise = page.getByRole('region').filter({
      has: page.getByRole('link', { name: 'Join to try it' }),
    });
    await exercise.evaluate((box) => box.scrollIntoView({ block: 'start' }));
    const exerciseBox = await boxOf(exercise);
    const contentsBox = await boxOf(contents);
    expect(contentsBox.y + contentsBox.height).toBeLessThan(exerciseBox.y);
    expect(exerciseBox.width).toBeGreaterThan(1200);
  });

  test('on a phone the bar opens the contents, and a picked step stops under it (S1-E11-123)', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(guideAddress);
    const nav = page.getByRole('navigation', { name: 'In this guide' });
    const bar = nav.getByRole('button');
    await expect(bar).toHaveAccessibleName(/^1 of \d+ · /);
    // Step 1: open the list and pick the fourth step.
    await bar.click();
    await nav.getByRole('link').nth(3).click();
    await expect(bar).toHaveAttribute('aria-expanded', 'false');
    await expect(bar).toHaveAccessibleName(/^4 of \d+ · /);
    // Step 2: its heading shows whole, under the bar.
    const heading = page
      .getByRole('list', { name: 'Steps' })
      .locator(':scope > li')
      .nth(3)
      .getByRole('heading', { level: 2 });
    await expect(heading).toBeInViewport({ ratio: 1 });
    const barBox = await boxOf(bar);
    const headingBox = await boxOf(heading);
    expect(headingBox.y).toBeGreaterThanOrEqual(barBox.y + barBox.height);
    expect(headingBox.y).toBeLessThan(barBox.y + barBox.height + 80);
  });

  test('with text from right to left the contents stand on the right (S1-E11-123)', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(guideAddress);
    const contents = page.getByRole('navigation', { name: 'In this guide' });
    await expect(contents).toBeVisible();
    await page.evaluate(() => (document.documentElement.dir = 'rtl'));
    const steps = page.getByRole('list', { name: 'Steps' });
    await expect.poll(async () => (await boxOf(contents)).x > (await boxOf(steps)).x).toBe(true);
    await expectNoSidewaysScroll(page);
  });

  test('every live guide opens in the new page as it is (S1-E11-123)', async ({ page }) => {
    test.slow();
    await page.setViewportSize({ width: 390, height: 844 });
    // Step 1: the addresses of every live guide, from the areas' pages.
    await page.goto('/guides');
    const areas = await linksMatching(page, /\/guides\/[a-z0-9-]+$/);
    const guides = new Set<string>();
    for (const area of areas) {
      await page.goto(area);
      for (const guide of await linksMatching(
        page,
        /\/guides\/(?!authors)[a-z0-9-]+\/[a-z0-9-]+$/,
      )) {
        guides.add(guide);
      }
    }
    expect(guides.size).toBeGreaterThan(5);
    // Step 2: each has its title, its steps and its exercise, no empty box and no sideways scroll.
    for (const guide of guides) {
      await test.step(guide, async () => {
        await page.goto(guide);
        await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
        await expect(page.getByRole('link', { name: 'Join to try it' })).toBeVisible();
        const steps = page.getByRole('list', { name: 'Steps' }).locator(':scope > li');
        expect(await steps.count()).toBeGreaterThan(0);
        for (const text of await steps.allInnerTexts()) expect(text.trim()).not.toBe('');
        await expectNoSidewaysScroll(page);
      });
    }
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
    const firstAnswer = await page.goto(guideAddress);
    const nextGuide = page.getByRole('link', { name: 'How to come up with a story idea' });
    await expect(nextGuide).toBeVisible();
    // Step 2: this guide and the cards came along with the page (S1-E5-46), no other guide and no
    // list of whole guides did, and the browser asks for none of them again.
    const html = (await firstAnswer?.text()) ?? '';
    const [, sentAlong = '{}'] = /id="start-data">(.*?)<\/script>/s.exec(html) ?? [];
    const answers = JSON.parse(sentAlong) as { everyone?: Record<string, unknown> };
    const brought = Object.keys(answers.everyone ?? {});
    const broughtGuides = brought.filter((name) => name.startsWith('rpc/guide_by_address'));
    expect(broughtGuides).toHaveLength(1);
    expect(broughtGuides[0]).toContain('"guide_address":"how-to-start-a-story"');
    expect(brought.some((name) => name.startsWith('rpc/guide_cards'))).toBe(true);
    expect(brought.some((name) => name.includes('"wanted_kind":"guide"'))).toBe(false);
    expect(asked.filter((name) => /^guide_|^website_content guide$/.test(name))).toEqual([]);
    // Step 3: the keyboard reaches a card, and its guide is asked for; opening it asks nothing more.
    await nextGuide.focus();
    const early = 'guide_by_address finding-a-story-idea';
    await expect.poll(() => asked).toContain(early);
    await nextGuide.press('Enter');
    await expect(
      page.getByRole('heading', { level: 1, name: 'How to come up with a story idea' }),
    ).toBeVisible();
    expect(asked.filter((name) => name === early)).toHaveLength(1);
  });

  test('the first HTML carries the search title, canonical, hreflang and Article data', async ({
    request,
  }) => {
    const html = await (await request.get(guideAddress)).text();
    // The seeded guide has a search title, and staff's search title wins in the tab (S1-E11-37).
    expect(html).toMatch(/<title[^>]*>How to start a story: examples and a weak opening fixed/);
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
