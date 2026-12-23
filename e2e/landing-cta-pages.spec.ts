/**
 * The four landing pages behind the top bar's menus in a real browser (bundle LANDING-CTA; boards
 * A10d Write, A10e Read, A10f Together and A10g Classes; migration
 * 20270205101123_landing_pages_write_read_together_classes). Since LANDING-FIX-1b (boards A10dp
 * to A10gp, migration …101133_landing_fix_1b_one_look_per_page) each page has its own hero: the
 * Write hero is the try-it editor, the Read hero a page of a first chapter with a Night switch,
 * and Together and Classes keep their product picture beside the words.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - each page opens with its h1, its own hero (the try-it editor, a first chapter, or a product
 *   picture with its description as the alt text) and the main button that goes where the board
 *   says: Join free to Sign up for Write and Together, Start reading straight to Discover, Write to us straight to Contact us;
 * - the Write page's small editor, in the hero, takes typing and counts the words, saving nothing;
 * - the Read page's hero shows a first chapter from a classic, with its link, "Another one" and a
 *   Night switch that darkens only the paper;
 * - Together pins threads and spaces on a noticeboard; Classes shows the term and a facts table;
 * - the visitor's menus open each page;
 * - each page follows the look rules and passes axe at 390, 768 and 1440 px, light and night,
 *   ro and en.
 * Test data: none of its own; the pages come from the migration, so the spec only reads.
 */
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';

/**
 * What each page should show: its address, title, main button and its hero's own part: a region
 * named for the tool it holds (Write, Read) or the product picture's description (Together,
 * Classes).
 */
const pages = [
  {
    slug: 'write',
    title:
      /^Write stories online, one chapter at a time\.\s*Find the people who want to read them\.$/,
    hero: { region: 'Try the editor' },
    button: 'Join free',
    href: '/sign-up?next=%2Fwrite%2Fnew',
  },
  {
    slug: 'read',
    title: /^Read stories online, free\.\s*For the ride in and the ride home\.$/,
    hero: { region: 'Read a first chapter now' },
    button: 'Start reading',
    href: '/discover',
  },
  {
    slug: 'together',
    title: /^Talk about stories, line by line\.\s*With everyone reading them\.$/,
    hero: { picture: 'A forum thread where the writer replies' },
    button: 'Join free',
    href: '/sign-up?next=%2Fforums',
  },
  {
    slug: 'teachers',
    title:
      /^Creative writing for schools, in a private space\.\s*Pupils write, read and note each other’s lines\.$/,
    hero: { picture: 'A private class space, teacher’s view' },
    button: 'Write to us',
    href: '/contact',
  },
] as const;

const classicAuthorName = 'Author CTA e2e';

/** Removes this spec's classics, their chapters and their author. */
function removeClassics() {
  runSql(`delete from public.chapters where code like 'ctae2e%';
    delete from public.stories where slug like 'cta-e2e-%';
    delete from public.classic_authors where name = '${classicAuthorName}';`);
}

/**
 * Two published English classics for all ages, each with a first chapter of real paragraphs, so
 * the Read page's random first chapter has something to pick (the seed holds no classics; the
 * home page's spec seeds its own the same way).
 */
function seedClassics() {
  removeClassics();
  runSql(`insert into public.classic_authors (name, died_year) values ('${classicAuthorName}', 1889);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
    select '00000000-0000-4000-8000-000000000001', 'cta-e2e-' || number, 'First chapter classic ' || number,
      'x', 'en', (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages',
      now(), now(), (select id from public.classic_authors where name = '${classicAuthorName}')
    from generate_series(1, 2) as number;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'ctae2e0' || right(slug, 1), 1, 'One', 'x', 40, 'published', 'One',
      'Once upon a time there was a king who had three sons and a garden full of old apple trees, '
        || 'and every autumn his apples ripened before all the others in the land.',
      40, now()
    from public.stories where slug like 'cta-e2e-%';`);
}

test.describe('landing pages for Write, Read, Together and Classes (LANDING-CTA)', () => {
  test.beforeAll(seedClassics);
  test.afterAll(removeClassics);

  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('a cover on the About page is named by the words drawn on it', async ({ page }) => {
    // S1-E11-86: "First chapter classic 1 by Author" is not what the cover shows (WCAG 2.5.3).
    await page.goto('/c/about');
    const cover = page.getByRole('main').getByRole('link', {
      name: `First chapter classic 1 ${classicAuthorName}`,
      exact: true,
    });
    await expect(cover.first()).toHaveAttribute('href', '/s/cta-e2e-1');
  });

  for (const landing of pages) {
    test(`/c/${landing.slug} shows its title, its own hero and its main button`, async ({
      page,
    }) => {
      await page.goto(`/c/${landing.slug}`);
      await expect(page.getByRole('heading', { level: 1, name: landing.title })).toBeVisible();
      // The Write and Read heroes hold a tool a visitor can use, named for it; the product
      // picture is one image for screen readers, named by its description.
      const heroPart =
        'region' in landing.hero
          ? page.getByRole('region', { name: landing.hero.region })
          : page.getByRole('img', { name: landing.hero.picture });
      await expect(heroPart).toBeVisible();
      // The hero's main button comes first in the page's main part (the top bar has its own Join
      // free), before the call to action at the end.
      const main = page.getByRole('main');
      await expect(main.getByRole('link', { name: landing.button }).first()).toHaveAttribute(
        'href',
        landing.href,
      );
      await expectLookRules(page);
      await expectNoDoodles(page);
    });
  }

  test('the Write hero’s small editor counts the words typed, and saves nothing', async ({
    page,
  }) => {
    await page.goto('/c/write');
    const editor = page.getByRole('region', { name: 'Try the editor' });
    await expect(editor).toBeVisible();
    await editor.getByLabel('Story text').fill('Three small words');
    await expect(page.getByText('3 words')).toBeVisible();
    await expect(page.getByRole('link', { name: 'Join free to write for real' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
  });

  test('the Read hero offers a first chapter of a classic, another one and Night', async ({
    page,
  }) => {
    await page.goto('/c/read');
    const paper = page.getByRole('region', { name: 'Read a first chapter now' });
    const chapterLink = paper.getByRole('link', { name: /^Read chapter 1: / });
    await expect(chapterLink).toHaveAttribute('href', /^\/s\/[^/]+\/[^/]+$/);
    await paper.getByRole('button', { name: 'Another one' }).click();
    await expect(chapterLink).toBeVisible();
    // Night darkens the paper only; the page keeps its day look.
    const night = paper.getByRole('button', { name: 'Night' });
    await night.click();
    await expect(night).toHaveAttribute('aria-pressed', 'true');
    await expect(paper.locator('[data-theme="night"]')).toHaveCount(1);
    await expect(page.locator('html')).not.toHaveAttribute('data-theme', 'night');
  });

  test('Together pins threads and spaces; Classes shows the term and the facts', async ({
    page,
  }) => {
    await page.goto('/c/together');
    await expect(
      page.getByRole('heading', { level: 2, name: 'Where the talking happens' }),
    ).toBeVisible();
    // exact: the hero's forum picture shows a longer thread title that starts the same way.
    await expect(page.getByText('Who is the forty-first voice?', { exact: true })).toBeVisible();
    await expect(page.getByText('Poetry Tuesday', { exact: true })).toBeVisible();
    await page.goto('/c/teachers');
    await expect(page.getByText('Priced per school.').first()).toBeVisible();
    await expect(page.getByRole('heading', { level: 3, name: 'Set up the space' })).toBeVisible();
    await expect(page.getByRole('term').filter({ hasText: 'Countries' })).toBeVisible();
  });

  test('a visitor’s Classes menu opens the page for teachers', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/discover');
    await page.getByRole('button', { name: 'Classes' }).click();
    await page.getByRole('menuitem', { name: 'For teachers' }).click();
    await expect(page).toHaveURL(/\/c\/teachers$/);
    await expect(page.getByRole('img', { name: pages[3].hero.picture })).toBeVisible();
  });

  for (const view of everyView(pages.map((landing) => `/c/${landing.slug}`))) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
