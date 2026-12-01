/**
 * The writing guides' public pages in a real browser (stories GUIDES-2 and GUIDES-3; boards A11 to
 * A15).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a signed-out visitor reads a guide at /ro/en/guides/start/how-to-start-a-story with its byline,
 *   steps, Try it, Next and the sign-up band, and the first HTML carries the search title (brand
 *   last), the canonical address, hreflang and the Article data;
 * - the Guides home, an area and the author page show, and an unknown guide says it isn't here;
 * - every Guides page passes axe and doesn't scroll sideways at 390, 768 and 1440 px, by day and
 *   at night, and keeps the look rules.
 * Test data: an area, an author and two guides published here straight into cms_versions (the
 * staff editor is GUIDES-4), deleted afterwards.
 */
import { expect, test } from './support/test';

import { checkScreen, screenWidths } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';

/** The seeded admin persona, credited as the one who published (as the staff editor would). */
const adminId = '00000000-0000-4000-8000-000000000009';

/** A guide's content as JSON, by its address, title, related guides and area order. */
function guideJson(title: string, order: number, related: string[]): string {
  return JSON.stringify({
    title,
    summary: 'Start when something changes, and end the first scene on a question.',
    subtitle: 'Start late, give readers one person to follow and one question to carry.',
    area: 'start',
    level: 'first_steps',
    order,
    minutes: 5,
    intro: 'A good opening makes one promise: something is about to change.',
    steps: [
      {
        heading: 'Start when something changes.',
        body: 'Skip the alarm clock. Begin on the day that is different.',
      },
      {
        heading: 'End the first scene with a question.',
        body: 'That question is what turns the page.',
      },
    ],
    example: {
      title: 'The Metamorphosis',
      author: 'Franz Kafka',
      text: 'The change is in the first sentence.',
      link: '',
    },
    tryIt: {
      title: 'Your first 150 words',
      text: 'Write the first 150 words of a story.',
      minutes: 10,
    },
    related,
    author: 'robert',
    picks: ['guides_home'],
    search: { title: '', description: '', hidden: false },
  });
}

/** Publishes one live version of a guide kind, as of today. */
function publish(kind: string, key: string, content: string): void {
  runSql(`
    insert into public.cms_versions (content_kind, entry_key, market_code, language_code, content,
      status, show_from, user_id, published_at)
    values ('${kind}', '${key}', null, 'en', '${content.replaceAll("'", "''")}'::jsonb,
      'published', public.romania_today(), '${adminId}', now());`);
}

const guideAddress = '/ro/en/guides/start/how-to-start-a-story';
const guidePages = [
  guideAddress,
  '/ro/en/guides',
  '/ro/en/guides/start',
  '/ro/en/guides/authors/robert',
];

test.describe('Writing guides (GUIDES-2, GUIDES-3)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    publish(
      'guide_area',
      'home',
      JSON.stringify({ title: 'Writing guides', summary: 'Short, practical guides.', order: 0 }),
    );
    publish(
      'guide_area',
      'start',
      JSON.stringify({
        title: 'Start',
        summary: 'Begin a story, find an idea and keep going.',
        order: 1,
      }),
    );
    publish(
      'guide_author',
      'robert',
      JSON.stringify({ name: 'Robert', role: 'Founder', bio: 'Wrote the first guides.' }),
    );
    publish(
      'guide',
      'how-to-start-a-story',
      guideJson('How to start a story', 1, ['finding-a-story-idea']),
    );
    publish('guide', 'finding-a-story-idea', guideJson('Finding a story idea', 2, []));
  });
  test.afterAll(() => {
    runSql(
      `delete from public.cms_versions where content_kind in ('guide', 'guide_area', 'guide_author');`,
    );
  });

  test('a visitor reads a guide with its byline, steps, Try it, Next and the sign-up band', async ({
    page,
  }) => {
    await page.goto(guideAddress);
    await expect(
      page.getByRole('heading', { level: 1, name: 'How to start a story' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Robert' })).toHaveAttribute(
      'href',
      '/ro/en/guides/authors/robert',
    );
    await expect(
      page.getByRole('heading', { level: 2, name: 'Start when something changes.' }),
    ).toBeVisible();
    await expect(page.getByRole('complementary', { name: 'Classic example' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Join to try it' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Finding a story idea' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Write the next chapter here' })).toBeVisible();
  });

  test('the first HTML carries the search title, canonical, hreflang and Article data', async ({
    request,
  }) => {
    const html = await (await request.get(guideAddress)).text();
    expect(html).toMatch(/<title[^>]*>How to start a story · [^<]+<\/title>/);
    expect(html).toContain(`<link rel="canonical" href="`);
    expect(html).toContain(`${guideAddress}">`);
    expect(html).toContain('hreflang="ro-RO"');
    expect(html).toContain('"@type":"Article"');
    expect(html).toContain('"@type":"BreadcrumbList"');
    expect(html).not.toContain('noindex');
  });

  test('the Guides home, the area and the author page show; an unknown guide isn’t here', async ({
    page,
  }) => {
    await page.goto('/ro/en/guides');
    await expect(page.getByRole('heading', { level: 1, name: 'Writing guides' })).toBeVisible();
    await expect(page.getByRole('heading', { level: 2, name: 'Start here' })).toBeVisible();
    await page.goto('/ro/en/guides/start');
    await expect(page.getByRole('heading', { level: 1, name: 'Start' })).toBeVisible();
    await expect(page.getByText('First steps').first()).toBeVisible();
    await page.goto('/ro/en/guides/authors/robert');
    await expect(page.getByRole('heading', { level: 1, name: 'Robert' })).toBeVisible();
    await page.goto('/ro/en/guides/start/no-such-guide');
    await expect(page.getByRole('heading', { name: 'This guide isn’t here' })).toBeVisible();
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
