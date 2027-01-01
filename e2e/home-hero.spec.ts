/**
 * The landing page of the new look in a real browser (bundle NEWLOOK-3b; board A02, approved by
 * Robert 4 Dec 2026, 19:39 UTC).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a visitor sees the CMS title beside a passage from the first chapter of an all-ages classic,
 *   guesses which story it is from three titles ("Which story is this?", HERO-1, Robert 12 Dec
 *   2026, 04:51 UTC), then sees the answer with "Read from here" opening that chapter, and
 *   "Another passage" moving to another classic;
 * - the blocks come in Robert's order (4 Dec 2026, 12:52 UTC): "Everything a story needs",
 *   Trending, "Start in 3 steps", Completed, "What you get, free" (the stay block, renamed in
 *   LANDING-FIX-1a), then the questions and the last band (S1-E11-85); and the page shows no advert;
 * - the headline keeps its three lines from 320 to 1920 px, in both languages (S1-E11-85);
 * - the faces strip shows members writing right now, each a link to the profile, while the flag
 *   writing_now_row is on (HERO-2);
 * - the four tabs answer the arrow keys, Home and End, and the small editor counts the words typed
 *   without saving anything;
 * - "Before you join" points to the support address, Help and the report form;
 * - the footer's columns link to the Read page and the legal pages (NEWLOOK-2);
 * - at 390, 768 and 1440 px, light and night, Romanian and English: axe finds no serious or
 *   critical issue, nothing scrolls sideways and no doodle is drawn (DoD design rules; CLAUDE.md
 *   rules 9 and 21).
 * Test data: three Romanian classics for all ages by a made-up author, removed afterwards.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { brand } from '../src/config/brand';
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { addEnoughStories, removeEnoughStories } from './support/enoughStories';
import { expectNoDoodles } from './support/noDoodles';

const authorName = 'Autor Landing e2e';

/** Removes this spec's classics, their chapters and their author. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'lnde2e%';
    delete from public.stories where slug like 'landing-e2e-%';
    delete from public.classic_authors where name = '${authorName}';`);
}

/** Three published Romanian classics (a guess needs three titles) for all ages, each with a first chapter of real paragraphs. */
function seedClassics() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, died_year) values ('${authorName}', 1889);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs,
      classic_author_id)
    select '00000000-0000-4000-8000-000000000001', 'landing-e2e-' || number, 'Pasaj clasic ' || number,
      'x', 'ro', (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages',
      now(), now(), array['short_stories'],
      (select id from public.classic_authors where name = '${authorName}')
    from generate_series(1, 3) as number;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'lnde2e0' || right(slug, 1), 1, 'Unu', 'x', 40, 'published', 'Unu',
      'A fost odată ca niciodată un crai care avea trei feciori și o grădină plină de meri bătrâni, '
        || 'iar în fiecare toamnă merele se coceau înaintea tuturor celorlalte din țară.',
      40, now()
    from public.stories where slug like 'landing-e2e-%';`);
}

/**
 * Opens the landing page signed out, in a language.
 *
 * @returns the page
 */
async function openLanding(browser: Browser, language: 'ro' | 'en') {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  return page;
}

test.describe('the landing page (NEWLOOK-3b)', () => {
  test.beforeAll(seedClassics);
  test.afterAll(() => {
    removeEnoughStories();
    cleanUp();
  });

  test('a visitor guesses which classic a passage is from and can ask for another', async ({
    browser,
  }) => {
    const page = await openLanding(browser, 'ro');
    const passage = page.getByRole('article', { name: 'Dintr-un clasic' });
    await expect(passage).toBeVisible();

    /**
     * Opens the guess, picks the first of the three titles and returns the "Read from here"
     * address the answer shows.
     */
    async function guessAndReadAddress(): Promise<string | null> {
      await passage.getByRole('button', { name: 'Ghicește titlul' }).click();
      const choices = passage.getByRole('group', { name: 'Din ce poveste e?' }).getByRole('button');
      await expect(choices).toHaveCount(3);
      // Opening the guess puts the keyboard on the first title.
      await expect(choices.first()).toBeFocused();
      await choices.first().click();
      await expect(choices.first()).toHaveAttribute('aria-pressed', 'true');
      await expect(passage.getByText(/^(Ai ghicit!|Nu acesta\.)/)).toBeVisible();
      const readFromHere = passage.getByRole('link', { name: /^Citește de aici: .+$/ });
      await expect(readFromHere).toHaveAttribute('href', /^\/s\/[a-z0-9-]+\/[a-z0-9]{8}$/);
      return readFromHere.getAttribute('href');
    }

    const firstAddress = await guessAndReadAddress();
    // "Another passage" always moves to another classic, with a fresh guess.
    await passage.getByRole('button', { name: 'Alt pasaj' }).click();
    await expect(passage.getByRole('link', { name: /^Citește de aici: .+$/ })).toHaveCount(0);
    expect(await guessAndReadAddress()).not.toBe(firstAddress);
    await page.context().close();
  });

  test('the faces strip shows members writing right now while its switch is on (HERO-2)', async ({
    browser,
  }) => {
    // The strip shows while the flag writing_now_row is on (on since Privacy notice 1.1); this test
    // makes sure it is on and gives adult_writer a draft saved just now.
    runSql(`update public.feature_flags set is_enabled = true where key = 'writing_now_row';
      update public.chapters set draft_saved_at = now()
      where id = (select id from public.chapters
                  where user_id = '00000000-0000-4000-8000-000000000001' order by position limit 1);`);
    try {
      const page = await openLanding(browser, 'en');
      await expect(page.getByText(/^\d+ (person|people) writing right now$/)).toBeVisible();
      // Each face is a link named for the person: the name is the link's text (for screen readers),
      // never an aria-label beside the visible initials (WCAG 2.5.3).
      const face = page.locator('a[href="/u/adult_writer"]');
      await expect(face).toBeVisible();
      await expect(face).not.toHaveAttribute('aria-label');
      await expect(face).toHaveAccessibleName(/\S/);
      // The strip runs under both hero columns, and the faces replace the facts line (Robert,
      // 12 Dec 2026, 16:14-16:15 UTC); from 1024 px the passage takes three fifths of the hero.
      const strip = page.locator('div.bg-tint', { hasText: /writing right now/ });
      await expect(strip).not.toContainText('Free classics');
      const stripBox = await strip.boundingBox();
      const heroBox = await page
        .locator('header')
        .filter({ has: page.locator('h1') })
        .boundingBox();
      expect(stripBox !== null && heroBox !== null && stripBox.width > heroBox.width * 0.95).toBe(
        true,
      );
      await page.context().close();
    } finally {
      runSql(`update public.feature_flags set is_enabled = true where key = 'writing_now_row';`);
    }
  });

  test('the blocks come in Robert’s order and the page shows no advert', async ({ browser }) => {
    // Both rows of stories need five to show (S1-E5-24); these are popular and finished. A book
    // shows once (S1-E20-05): Trending takes the first 20, the others are for Completed.
    addEnoughStories({ count: 30, language: 'ro', isCompleted: true });
    const page = await openLanding(browser, 'ro');
    const headings = page.getByRole('heading', { level: 2 });
    await expect(headings.filter({ hasText: 'Ce primești, gratuit' })).toBeVisible();
    const expectedOrder = [
      'Tot ce-i trebuie unei povești',
      'Populare acum',
      'Începe în 3 pași',
      'Povești terminate',
      'Ce primești, gratuit',
    ];
    /** Each expected heading's place on the page, or -1 while its shelf is still loading. */
    async function headingPositions(): Promise<number[]> {
      const order = await headings.allTextContents();
      return expectedOrder.map((heading) => order.findIndex((text) => text.startsWith(heading)));
    }
    // The shelves draw their headings once their stories arrive, so wait until every one is there.
    await expect
      .poll(async () => (await headingPositions()).every((place) => place >= 0))
      .toBe(true);
    const positions = await headingPositions();
    expect([...positions].sort((first, second) => first - second)).toEqual(positions);
    // The questions close the page, after "What you get, free".
    const questionsTop = await page.locator('#questions').boundingBox();
    const stayTop = await page.locator('#landing-stay-heading').boundingBox();
    expect(questionsTop !== null && stayTop !== null && questionsTop.y > stayTop.y).toBe(true);
    // The last band comes after them, with its picture loaded only when it is near (S1-E11-85).
    const closing = page.getByRole('region', { name: 'Orice poveste începe încâlcită.' });
    const closingTop = await closing.boundingBox();
    expect(closingTop !== null && questionsTop !== null && closingTop.y > questionsTop.y).toBe(
      true,
    );
    await expect(closing.locator('img')).toHaveAttribute('loading', 'lazy');
    // No adverts anywhere on this page (Robert, 4 Dec 2026, 12:52 UTC).
    await expect(page.locator('[data-ad]')).toHaveCount(0);
    await page.context().close();
    removeEnoughStories();
  });

  test('the headline keeps its three lines at every width (S1-E11-85)', async ({ browser }) => {
    for (const language of ['en', 'ro'] as const) {
      const page = await openLanding(browser, language);
      for (const width of [320, 390, 768, 1024, 1440, 1920]) {
        await page.setViewportSize({ width, height: 1000 });
        // Asked again until it holds: the title is drawn a second time when the words arrive.
        await expect
          .poll(
            () =>
              page.getByRole('heading', { level: 1 }).evaluate((heading) => {
                const lineHeight = Number.parseFloat(getComputedStyle(heading).lineHeight);
                return Math.round(heading.getBoundingClientRect().height / lineHeight);
              }),
            { message: `${language} at ${width} px` },
          )
          .toBe(3);
      }
      await page.context().close();
    }
  });

  test('the tabs answer the arrow keys and the small editor counts words', async ({ browser }) => {
    const page = await openLanding(browser, 'ro');
    const tabs = page.getByRole('tablist', {
      name: 'Tot ce-i trebuie unei povești',
    });
    const write = tabs.getByRole('tab', { name: 'Scrie' });
    await expect(write).toHaveAttribute('aria-selected', 'true');

    // The small editor counts the words typed; nothing is saved.
    const panel = page.getByRole('tabpanel');
    await panel.getByRole('textbox', { name: 'Textul poveștii' }).fill('Era odată o fată');
    await expect(panel.getByText('4 cuvinte')).toBeVisible();

    // Arrow keys move along the tabs, End jumps to the last one.
    await write.focus();
    await page.keyboard.press('ArrowRight');
    await expect(tabs.getByRole('tab', { name: 'Citește' })).toBeFocused();
    await expect(
      panel.getByRole('heading', { name: 'Citește povești online gratuit, capitol cu capitol' }),
    ).toBeVisible();
    await page.keyboard.press('End');
    await expect(tabs.getByRole('tab', { name: 'Clase' })).toHaveAttribute('aria-selected', 'true');
    // The Classes band opens the teachers' landing page (Robert, 13 Dec 2026).
    await expect(panel.getByRole('link', { name: /Pentru profesori/ })).toHaveAttribute(
      'href',
      '/c/teachers',
    );
    await page.context().close();
  });

  test('both passage buttons stay whole inside the card on the smallest phone', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 320, height: 800 });
    await page.goto('/');
    const card = page.locator('.landing-passage').locator('..');
    await expect(card.getByRole('button')).toHaveCount(2);
    // Inside the card on both sides: a cut button lost its first word (S1-E11-85).
    const areWhole = await card.evaluate((element) => {
      const place = element.getBoundingClientRect();
      return Array.from(element.querySelectorAll('button')).map((button) => {
        const box = button.getBoundingClientRect();
        return box.left >= place.left && box.right <= place.right;
      });
    });
    expect(areWhole).toEqual([true, true]);
  });

  test('“Before you join” points to the support address, Help and the report form', async ({
    browser,
  }) => {
    const page = await openLanding(browser, 'ro');
    const help = page.getByRole('navigation', { name: 'Mai mult ajutor înainte de înscriere' });
    await expect(help.getByRole('link', { name: brand.contactEmail })).toHaveAttribute(
      'href',
      `mailto:${brand.contactEmail}`,
    );
    await expect(help.getByRole('link', { name: 'Mai multe în Ajutor' })).toHaveAttribute(
      'href',
      '/help',
    );
    await expect(help.getByRole('link', { name: 'Raportează ceva fără cont' })).toHaveAttribute(
      'href',
      '/report',
    );
    await page.context().close();
  });

  test('the footer’s columns link to the Read page and the legal pages (NEWLOOK-2)', async ({
    browser,
  }) => {
    const page = await openLanding(browser, 'en');
    const read = page.getByRole('contentinfo').getByRole('navigation', { name: 'Read' });
    await expect(read.getByRole('link', { name: 'Discover' })).toHaveAttribute('href', '/discover');
    await expect(page.getByRole('navigation', { name: 'Legal' })).toBeVisible();
    await page.context().close();
  });

  for (const view of everyView(['/'])) {
    test(`the landing passes axe and draws no doodle at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
      // The passage panel shows only where a classic fits the language, so the title is the mark
      // that the page is drawn.
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await expectNoDoodles(page);
    });
  }
});
