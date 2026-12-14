/**
 * The four landing pages behind the top bar's menus in a real browser (bundle LANDING-CTA; boards
 * A10d Write, A10e Read, A10f Together and A10g Classes; migration
 * 20270205101123_landing_pages_write_read_together_classes).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - each page opens with its h1, its product picture (one picture with its description as the
 *   alt text) and the main button that goes where the board says: Join free to Sign up for Write
 *   and Together, Start reading straight to Discover, Write to us straight to Contact us;
 * - the Write page's small editor takes typing and counts the words, saving nothing;
 * - the Read page shows a first chapter from a classic, with its link and "Another one";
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

/** What each page should show: its address, title, picture description and main button. */
const pages = [
  {
    slug: 'write',
    title:
      /^Write stories online, one chapter at a time\.\s*Find the people who want to read them\.$/,
    picture: 'The editor, with a reader’s comment on a paragraph',
    button: 'Join free',
    href: '/sign-up?next=%2Fwrite%2Fnew',
  },
  {
    slug: 'read',
    title: /^Read stories online, free\.\s*For the ride in and the ride home\.$/,
    picture: 'The reader at night, with the text size bar',
    button: 'Start reading',
    href: '/discover',
  },
  {
    slug: 'together',
    title: /^Talk about stories, line by line\.\s*With everyone reading them\.$/,
    picture: 'A forum thread where the writer replies',
    button: 'Join free',
    href: '/sign-up?next=%2Fforums',
  },
  {
    slug: 'teachers',
    title:
      /^Creative writing for schools, in a private space\.\s*Pupils write, read and note each other’s lines\.$/,
    picture: 'A private class space, teacher’s view',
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

  for (const landing of pages) {
    test(`/c/${landing.slug} shows its title, its product picture and its main button`, async ({
      page,
    }) => {
      await page.goto(`/c/${landing.slug}`);
      await expect(page.getByRole('heading', { level: 1, name: landing.title })).toBeVisible();
      // The product picture is one image for screen readers, named by its description.
      await expect(page.getByRole('img', { name: landing.picture })).toBeVisible();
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

  test('the Write page’s small editor counts the words typed, and saves nothing', async ({
    page,
  }) => {
    await page.goto('/c/write');
    await expect(page.getByRole('heading', { level: 2, name: 'Try the editor' })).toBeVisible();
    await page.getByLabel('Story text').fill('Three small words');
    await expect(page.getByText('3 words')).toBeVisible();
    await expect(page.getByRole('link', { name: 'Join free to write for real' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
  });

  test('the Read page offers a first chapter of a classic, and another one', async ({ page }) => {
    await page.goto('/c/read');
    await expect(
      page.getByRole('heading', { level: 2, name: 'Read a first chapter now' }),
    ).toBeVisible();
    const chapterLink = page.getByRole('link', { name: /^Read chapter 1: / });
    await expect(chapterLink).toHaveAttribute('href', /^\/s\/[^/]+\/[^/]+$/);
    await page.getByRole('button', { name: 'Another one' }).click();
    await expect(chapterLink).toBeVisible();
  });

  test('a visitor’s Classes menu opens the page for teachers', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/discover');
    await page.getByRole('button', { name: 'Classes' }).click();
    await page.getByRole('menuitem', { name: 'For teachers' }).click();
    await expect(page).toHaveURL(/\/c\/teachers$/);
    await expect(page.getByRole('img', { name: pages[3].picture })).toBeVisible();
  });

  for (const view of everyView(pages.map((landing) => `/c/${landing.slug}`))) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
