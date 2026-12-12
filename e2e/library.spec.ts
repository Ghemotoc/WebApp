/**
 * The reader's library and their place in every chapter, in a real browser (story S1-E4-03;
 * board 3.7 Library).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a reader scrolls a chapter and leaves; on another device (a fresh browser) the chapter offers
 *   to go back there, and the Library's "Continue reading" shows the story with "Continue" and
 *   the story page says "Continue chapter 1" (first criterion);
 * - the story page's Library drop-down saves a story for later; the Library's shelves show
 *   Reading, Saved and Finished with their sizes, and the shelf's See all page lists it
 *   (second and fifth criteria);
 * - a visitor gets a log-in card, never anyone's library (third criterion);
 * - the Library passes axe at 390 px, light, ro and en, and it draws no doodle
 *   at 1440, 768 and 390 px (DoD design rules);
 * - with a writer and a story followed, the Following cards stay inside a 390 px screen (the
 *   accessibility check of 6 Nov 2026 found them 19 px too wide; WCAG 1.4.10, CLAUDE.md rule 21).
 * - the Library's Shelves tab comes in board C01's order (the bookshelves, Reading days, a banner,
 *   Written by you), the Following tab holds What you follow and the second banner, and a new
 *   reader's Shelves tab is board C08's: "No bookshelves yet" with "Find a story" and "Make a
 *   bookshelf", and no ready-made bookshelf (NEWLOOK-6; V86, Robert, 12 Dec 2026). Continue
 *   reading sits on History and Reading, Saved and Finished on Reading lists.
 * - no plan copy shows in the Library: the top says "Private · Only you see bookshelves" and
 *   no line counts shelves or places (V86 and V87, Robert, 12 Dec 2026).
 * Test data: adult_writer's story "Raftul bibliotecii" with two chapters (the first long enough to
 *   scroll); teen_17 reads it. All removed afterwards.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const readerId = '00000000-0000-4000-8000-000000000002';
const storySlug = 'library-e2e';

/** Removes the spec's story, its chapters and the reader's library rows. */
function cleanUp() {
  runSql(`delete from public.reading_positions where user_id = '${readerId}';
    delete from public.library_entries where user_id = '${readerId}';
    delete from public.follows_users where user_id = '${readerId}';
    delete from public.follows_stories where user_id = '${readerId}';
    delete from public.chapters where code like 'libre2e%';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'teen_17';`);
}

/** The story: two published chapters, the first with 80 paragraphs so it scrolls on any screen. */
function seedStory() {
  cleanUp();
  const longText = Array.from(
    { length: 80 },
    (_, index) =>
      `Paragraful ${index + 1} al capitolului, cu destule cuvinte cât să umple un rând.`,
  ).join('\n\n');
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${storySlug}', 'Raftul bibliotecii', 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select stories.id, stories.user_id, 'libre2e' || place, place, 'Capitol', 'x', 1000, 'published',
      'Capitolul ' || place, $text$${longText}$text$, 1000, now()
    from public.stories cross join generate_series(1, 2) as place
    where stories.slug = '${storySlug}';`);
}

/** Opens a page in a fresh browser context (a new device), as a persona or a visitor. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName | null,
  path: string,
  language: 'en' | 'ro' = 'en',
) {
  const context = await browser.newContext();
  if (persona !== null) {
    runSql(`update public.profiles set locale = '${language}' where handle = '${persona}';`);
    await useSessionInBrowser(context, (await signInPersona(persona)).session);
  }
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('library and continue reading (S1-E4-03)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStory);
  test.afterAll(cleanUp);

  test('the place is kept when the reader leaves and offered on another device', async ({
    browser,
  }) => {
    // Step 1: read part of chapter 1, then leave (the save runs when the page goes away).
    const page = await openAs(browser, 'teen_17', `/s/${storySlug}/libre2e1`);
    await expect(page.getByRole('heading', { level: 1, name: 'Capitolul 1' })).toBeVisible();
    await page.mouse.wheel(0, 2500);
    await expect
      .poll(
        () =>
          runSql(
            `select count(*) from public.reading_positions where user_id = '${readerId}';`,
          ).trim(),
        {
          timeout: 10000,
        },
      )
      .toBe('1');
    await page.context().close();
    // Step 2: another device finds the place in the chapter.
    const again = await openAs(browser, 'teen_17', `/s/${storySlug}/libre2e1`);
    await expect(again.getByText(/You stopped \d+% of the way through this chapter/)).toBeVisible();
    await again.getByRole('button', { name: 'Go back there' }).click();
    await expect(again.getByRole('button', { name: 'Go back there' })).toBeHidden();
    // Step 3: the Library and the story page offer it too.
    // NEWLOOK-6 (board C01): Continue reading sits on the History tab.
    await again.goto('/library?tab=history');
    const card = again
      .getByRole('region', { name: 'Continue reading' })
      .getByRole('listitem')
      .filter({ has: again.getByRole('heading', { name: 'Raftul bibliotecii' }) });
    await expect(card).toContainText('chapter 1');
    await expect(card.getByRole('link', { name: 'Continue Raftul bibliotecii' })).toHaveAttribute(
      'href',
      `/s/${storySlug}/libre2e1`,
    );
    // Home's sky block carries the story read last (NEWLOOK-3, board A01, story 1.1).
    await again.goto('/');
    const heroCard = again.locator('section[aria-labelledby="home-new-chapter"]');
    await expect(heroCard.getByRole('heading', { name: 'Raftul bibliotecii' })).toBeVisible();
    await expect(heroCard.getByRole('meter')).toBeVisible();
    await expect(
      heroCard.getByRole('link', { name: /^(Finish|Continue|Start) chapter \d+$/ }),
    ).toHaveAttribute('href', /\/s\/.+\/libre2e1$/);
    await again.goto(`/s/${storySlug}`);
    await expect(again.getByRole('link', { name: 'Continue chapter 1' })).toBeVisible();
    // Bundle 2 (board B01): the drop-down sits in the sheet "In library" opens.
    await again.getByRole('button', { name: 'In library' }).click();
    await expect(again.getByLabel('Library')).toHaveValue('reading');
  });

  test('the Library drop-down saves a story for later, and the shelves list it', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'teen_17', `/s/${storySlug}`);
    await page.getByRole('button', { name: /^(Add to|In) library$/ }).click();
    await page.getByLabel('Library').selectOption('saved');
    await expect
      .poll(() =>
        runSql(`select shelf from public.library_entries where user_id = '${readerId}';`).trim(),
      )
      .toBe('saved');
    // NEWLOOK-6 (board C01): Reading, Saved and Finished sit on the Reading lists tab.
    await page.goto('/library?tab=lists');
    const shelves = page.getByRole('group', { name: 'Shelf' });
    await expect(shelves.getByRole('radio', { name: 'Reading · 0' })).toBeChecked();
    await shelves.getByText('Saved · 1').click();
    await expect(page.getByRole('link', { name: /Raftul bibliotecii/ }).first()).toBeVisible();
    await page.goto('/library/saved');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Saved for later');
    await expect(page.getByRole('link', { name: /Raftul bibliotecii/ }).first()).toBeVisible();
  });

  test('a chapter out after the story was saved puts a dot on its cover and says so', async ({
    browser,
  }) => {
    // Design books item 16, "Show what is inside": the story was saved in the test above; a new
    // chapter now comes out, after the save.
    runSql(`update public.stories set last_chapter_published_at = now() + interval '1 minute'
      where slug = '${storySlug}';`);
    const page = await openAs(browser, 'teen_17', '/library?tab=lists');
    await page.getByRole('group', { name: 'Shelf' }).getByText('Saved · 1').click();
    const card = page
      .getByRole('listitem')
      .filter({ has: page.getByRole('link', { name: /Raftul bibliotecii/ }) })
      .first();
    await expect(card).toContainText('new chapter');
    await expect(card.locator('[data-new-chapter-dot]')).toBeVisible();
    await page.context().close();
  });

  test('a visitor gets a log-in card, never a library', async ({ browser }) => {
    const page = await openAs(browser, null, '/library');
    await expect(page.getByRole('heading', { name: 'Keep a library' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Log in' }).last()).toHaveAttribute(
      'href',
      '/sign-in',
    );
    await page.goto('/library/saved');
    await expect(page.getByRole('link', { name: /Raftul bibliotecii/ })).toHaveCount(0);
  });

  test('the Library draws no doodle at any width', async ({ browser }) => {
    const page = await openAs(browser, 'teen_17', '/library');
    await expect(page.getByRole('heading', { level: 1, name: 'Library' })).toBeVisible();
    for (const width of [1440, 768, 390]) {
      await page.setViewportSize({ width, height: 900 });
      await expectNoDoodles(page);
    }
  });

  test('the Following cards fit a 390 px screen with a writer and a story followed', async ({
    browser,
  }) => {
    // Step 1: the reader follows the story's writer and the story, so both cards have a row.
    runSql(`insert into public.follows_users (user_id, followed_user_id)
        values ('${readerId}', '00000000-0000-4000-8000-000000000001');
      insert into public.follows_stories (user_id, story_id)
        select '${readerId}', id from public.stories where slug = '${storySlug}';`);
    // Step 2: the Library's Following tab on a phone, with nothing scrolling sideways.
    const page = await openAs(browser, 'teen_17', '/library?tab=following');
    await page.setViewportSize({ width: 390, height: 900 });
    await expect(page.getByRole('heading', { level: 3, name: 'Stories · 1' })).toBeVisible();
    await expect(page.getByRole('heading', { level: 3, name: 'Writers · 1' })).toBeVisible();
    const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    expect(pageWidth).toBeLessThanOrEqual(390);
    await page.context().close();
  });

  test('the Shelves tab comes in board C01’s order, and Following holds the second banner', async ({
    browser,
  }) => {
    // adult_writer has stories of their own, so the Library isn't new and Written by you shows.
    const page = await openAs(browser, 'adult_writer', '/library');
    await page.setViewportSize({ width: 1440, height: 900 });
    const tabs = page.getByRole('navigation', { name: 'Library' });
    await expect(tabs.getByRole('link', { name: 'Shelves' })).toHaveAttribute(
      'aria-current',
      'page',
    );
    await expect(page.getByRole('heading', { level: 2, name: 'Written by you' })).toBeVisible();
    await expect(page.locator('main [data-ad]')).toHaveCount(1);
    await expect(page.locator('#reading-days')).toBeVisible();
    // Reading days (or its invitation) comes before the banner, and Written by you after it.
    const order = await page
      .locator('main #reading-days, main [data-ad], main h2')
      .evaluateAll((parts) =>
        parts.map((part) => {
          if (part.hasAttribute('data-ad')) return 'banner';
          if (part.id === 'reading-days') return 'reading days';
          return part.textContent ?? '';
        }),
      );
    expect(order.indexOf('reading days')).toBeLessThan(order.indexOf('banner'));
    expect(order.indexOf('Written by you')).toBeGreaterThan(order.indexOf('banner'));
    // The Following tab holds What you follow and the page's second banner.
    await tabs.getByRole('link', { name: 'Following' }).click();
    await expect(page).toHaveURL(/\/library\?tab=following$/);
    await expect(page.getByRole('heading', { level: 2, name: 'What you follow' })).toBeVisible();
    await expect(page.locator('main [data-ad]')).toHaveCount(1);
    await page.context().close();
  });

  test('a new reader’s Library is board C08’s, with Find a story and Make a bookshelf', async ({
    browser,
  }) => {
    // support keeps no library: nothing shelved, no bookshelf, nobody followed (board C08).
    const page = await openAs(browser, 'support', '/library');
    await expect(page.getByRole('heading', { level: 2, name: 'No bookshelves yet' })).toBeVisible();
    await expect(
      page.getByText('Group stories that belong together. Stories you start show in History.'),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Find a story' })).toHaveAttribute(
      'href',
      '/discover',
    );
    await expect(page.getByRole('button', { name: 'Make a bookshelf' })).toBeVisible();
    // V86 (Robert, 12 Dec 2026): no ready-made "First bookshelf" and no row of empty places.
    await expect(page.getByRole('heading', { level: 2, name: 'First bookshelf' })).toHaveCount(0);
    await expect(page.getByRole('link', { name: /^Empty place/ })).toHaveCount(0);
    await expect(page.getByRole('heading', { level: 2, name: 'Written by you' })).toHaveCount(0);
    await page.goto('/library?tab=following');
    await expect(
      page.getByText('Follow writers and stories to hear when something new is out.'),
    ).toBeVisible();
    await page.context().close();
  });

  test('the Library shows no plan copy, only that bookshelves are private', async ({ browser }) => {
    // V86 and V87 (Robert, 12 Dec 2026): plan details live only in Settings › Plan, /c/plans and
    // Help, so the Library never counts shelves against a plan.
    const page = await openAs(browser, 'support', '/library');
    await expect(page.getByText('Only you see bookshelves')).toBeVisible();
    const main = page.getByRole('main');
    await expect(
      main.getByText(/free plan|of 3 bookshelves|shelves of 10|of 10 books/i),
    ).toHaveCount(0);
    await expect(main.getByText(/Free while we test|open to everyone for now/)).toHaveCount(0);
    await page.context().close();
  });

  for (const language of ['ro', 'en'] as const) {
    test(`axe: the Library at 390 px, light, ${language}`, async ({ browser }) => {
      const page = await openAs(browser, 'teen_17', '/library', language);
      await checkScreen(page, { address: '/library', width: 390, theme: 'light', language });
    });
  }
});
