/**
 * End-to-end tests for what readers see of a series (story PREMIUM-2d; Robert, 30 Nov 2026;
 * board B20 the reader's series page).
 *
 * What it proves:
 * - the series page, with Follow the series, Share and "In every book", passes axe at 390, 768
 *   and 1440 px, by day and at night, in Romanian and English;
 * - Follow the series follows (the button turns into "Following the series") and is saved;
 * - Share opens "Share this series" with the series page's link;
 * - the hero's one main button opens the first book, and each book has a "Story page" link named
 *   for its book (board B20, NEWLOOK-5b);
 * - "In every book" lists Mara Rus, and "See the cast and places" opens the first book's Atlas,
 *   where her card says "From the series · <name>".
 * Personas: adult_writer (the writer), blocker (an adult reader; their block is only on `blocked`).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000015';
const seriesSlug = 'cartile-sarii-follow-e2e';
const seriesName = 'Cărțile sării follow e2e';
const readerAddress = `/series/${seriesSlug}`;

/** Removes this spec's stories and series (the follows go with the series). */
function cleanUp() {
  runSql(`
    delete from public.story_series where user_id = '${writerId}' and slug = '${seriesSlug}';
    delete from public.stories where slug like 'follow-e2e-%';
    update public.profiles set locale = 'ro' where id = '${readerId}';`);
}

/** One of the writer's stories with a published chapter and its characters public. */
function seedStory(storySlug: string, title: string, chapterCode: string) {
  runSql(`
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${writerId}', '${storySlug}', '${title}', 'Un lac sub pământ.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
    select id, user_id, '${chapterCode}', 1, 'published', 'Unu', 'Text sintetic.'
    from public.stories where slug = '${storySlug}';
    insert into public.story_plans (story_id, user_id, public_areas)
    select id, user_id, array['characters'] from public.stories where slug = '${storySlug}'
    on conflict (story_id) do update set public_areas = array['characters'];`);
}

/** Two books in a series; Mara Rus is made in book 1 and used in book 2. */
function seedSeries() {
  seedStory('follow-e2e-one', 'Corul din salină', 'fole2e01');
  seedStory('follow-e2e-two', 'Lacul de sub Turda', 'fole2e02');
  runSql(`
    insert into public.story_series (user_id, name, slug) values ('${writerId}', '${seriesName}', '${seriesSlug}');
    insert into public.story_series_stories (series_id, story_id, user_id, position)
    select series.id, stories.id, '${writerId}', case stories.slug when 'follow-e2e-one' then 1 else 2 end
    from public.story_series as series, public.stories
    where series.slug = '${seriesSlug}' and stories.slug like 'follow-e2e-%';
    insert into public.story_characters (story_id, user_id, name, role, series_id)
    select stories.id, '${writerId}', 'Mara Rus', 'protagonist',
      (select id from public.story_series where slug = '${seriesSlug}')
    from public.stories where slug = 'follow-e2e-one';
    insert into public.story_series_item_uses (series_id, story_id, user_id, item_kind, item_id)
    select characters.series_id, (select id from public.stories where slug = 'follow-e2e-two'),
      '${writerId}', 'character', characters.id
    from public.story_characters as characters
    where characters.name = 'Mara Rus' and characters.user_id = '${writerId}'
      and characters.series_id is not null;`);
}

/** Opens the series page in English as the reader, in a fresh browser context. */
async function openAsReader(browser: Browser): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${readerId}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('blocker')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(readerAddress);
  return page;
}

test.describe('What readers see of a series (PREMIUM-2d)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedSeries();
  });
  test.afterAll(cleanUp);

  everyView([readerAddress]).forEach((view) => {
    test(`${view.address} passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${readerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('blocker')).session);
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await expectNoDoodles(page);
      await context.close();
    });
  });

  test('Follow the series, Share, the main button, Story page links and In every book', async ({
    browser,
  }) => {
    const page = await openAsReader(browser);
    await expect(page.getByRole('heading', { level: 1, name: seriesName })).toBeVisible();
    // Follow the series: the button turns pressed and the follow is saved.
    const follow = page.getByRole('button', { name: `Follow the series ${seriesName}` });
    await follow.click();
    await expect(
      page.getByRole('button', { name: `Following the series ${seriesName}` }),
    ).toHaveAttribute('aria-pressed', 'true');
    await expect
      .poll(() =>
        runSql(`select count(*) from public.follows_series where user_id = '${readerId}'`),
      )
      .toBe('1');
    // Share: the dialog holds the series page's link.
    await page.getByRole('button', { name: `Share ${seriesName}` }).click();
    const dialog = page.getByRole('dialog', { name: 'Share this series' });
    await expect(dialog.getByRole('textbox')).toHaveValue(new RegExp(`/series/${seriesSlug}$`));
    await dialog.getByRole('button', { name: 'Done' }).click();
    // Board B20 (NEWLOOK-5b): one main button in the hero opens the first book, and each book has
    // a small "Story page" link named for its book.
    await expect(page.getByRole('link', { name: 'Start reading', exact: true })).toHaveAttribute(
      'href',
      /\/s\/follow-e2e-one\//,
    );
    await expect(page.getByRole('link', { name: 'Story page: Corul din salină' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Story page: Lacul de sub Turda' })).toBeVisible();
    // In every book: Mara Rus, and the cast in the first book's Atlas, labelled with the series.
    const everyBook = page.getByRole('region', { name: 'In every book' });
    await expect(everyBook.getByText('Mara Rus')).toBeVisible();
    await everyBook.getByRole('link', { name: 'See the cast and places' }).click();
    await expect(page).toHaveURL(/\/s\/follow-e2e-one\/atlas\/characters$/);
    await expect(page.getByText(`From the series · ${seriesName}`)).toBeVisible();
    await page.context().close();
  });
});
