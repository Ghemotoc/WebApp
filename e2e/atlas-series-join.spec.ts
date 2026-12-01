/**
 * End-to-end tests for "What the book brings" when a book joins a series (story PREMIUM-2c;
 * Robert, 30 Nov 2026; board E41 "A book joins the series").
 *
 * What it proves:
 * - the page passes axe at 390, 768 and 1440 px, by day and at night, in Romanian and English;
 * - the same-name Mara Rus shows side by side; Merge into one with "This book: 14" picked keeps
 *   one Mara Rus in the series with the book's age, and Add to the series moves Teo Stan (moved by
 *   default) and keeps the idea in the book (kept by default), then opens the series Atlas;
 * - a book with nothing of its own to bring is skipped, straight to the series Atlas.
 * Persona: adult_writer (the writer of both books).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const seriesSlug = 'cartile-sarii-join-e2e';
const seriesName = 'Cărțile sării join e2e';
const firstBook = 'join-e2e-one';
const secondBook = 'join-e2e-two';
const joinAddress = `/plan/series/${seriesSlug}/add/${secondBook}`;

/** Removes this spec's stories and series. */
function cleanUp() {
  runSql(`
    delete from public.story_series where user_id = '${writerId}' and slug = '${seriesSlug}';
    delete from public.stories where slug like 'join-e2e-%';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** One of the writer's stories. */
function seedStory(storySlug: string, title: string) {
  runSql(`
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating)
    values ('${writerId}', '${storySlug}', '${title}', 'Un lac sub pământ.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages');`);
}

/**
 * The series with both books: Mara Rus, a series character made in book 1, and book 2 joining
 * with its own Mara Rus, Teo Stan and an idea.
 */
function seedSeries() {
  seedStory(firstBook, 'Corul din salină');
  seedStory(secondBook, 'Lacul de sub Turda');
  runSql(`
    insert into public.story_series (user_id, name, slug) values ('${writerId}', '${seriesName}', '${seriesSlug}');
    insert into public.story_series_stories (series_id, story_id, user_id, position)
    select series.id, stories.id, '${writerId}', case stories.slug when '${firstBook}' then 1 else 2 end
    from public.story_series as series, public.stories
    where series.slug = '${seriesSlug}' and stories.slug like 'join-e2e-%';
    insert into public.story_characters (story_id, user_id, name, role, sheet, series_id)
    select stories.id, '${writerId}', 'Mara Rus', 'protagonist', '{"age_or_born": "13", "voice": "Alto"}',
      (select id from public.story_series where slug = '${seriesSlug}')
    from public.stories where slug = '${firstBook}';
    insert into public.story_characters (story_id, user_id, name, role, sheet)
    select stories.id, '${writerId}', name, 'protagonist', sheet::jsonb
    from public.stories, (values ('Mara Rus', '{"age_or_born": "14", "voice": "Alto"}'),
      ('Teo Stan', '{}')) as people (name, sheet)
    where slug = '${secondBook}';
    insert into public.story_ideas (story_id, user_id, kind, body)
    select id, '${writerId}', 'idea', 'The night shift' from public.stories where slug = '${secondBook}';`);
}

/** Opens an address in English as the writer, in a fresh browser context. */
async function openAsWriter(browser: Browser, path: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('What a book brings when it joins a series (PREMIUM-2c)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedSeries();
  });
  test.afterAll(cleanUp);

  everyView([joinAddress]).forEach((view) => {
    test(`${view.address} passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await expectNoDoodles(page);
      await context.close();
    });
  });

  test('Merge into one keeps one Mara Rus with the picked age, and Teo Stan moves', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, joinAddress);
    await expect(
      page.getByRole('heading', { level: 1, name: 'What Lacul de sub Turda brings' }),
    ).toBeVisible();
    await expect(page.getByText(`Adding book 2 to ${seriesName}`)).toBeVisible();
    const pair = page.getByRole('region', { name: 'Same name: Mara Rus' });
    await expect(pair.getByText('In the series (from book 1)')).toBeVisible();
    await expect(pair.getByRole('radio', { name: 'Merge into one' })).toBeChecked();
    await pair.getByRole('radio', { name: 'This book: 14' }).check();
    await page.getByRole('button', { name: 'Add to the series' }).click();
    await expect(page).toHaveURL(new RegExp(`/plan/series/${seriesSlug}$`));
    expect(
      runSql(`select string_agg(name || ':' || coalesce(sheet ->> 'age_or_born', '') || ':' ||
          (series_id is not null)::text, ',' order by name)
        from public.story_characters where name in ('Mara Rus', 'Teo Stan') and user_id = '${writerId}'`),
    ).toBe('Mara Rus:14:true,Teo Stan::true');
    expect(
      runSql(`select (series_id is null)::text from public.story_ideas
        where body = 'The night shift' and user_id = '${writerId}'`),
    ).toBe('true');
    await page.context().close();
  });

  test('a book with nothing of its own to bring goes straight to the series Atlas', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, `/plan/series/${seriesSlug}/add/${firstBook}`);
    await expect(page).toHaveURL(new RegExp(`/plan/series/${seriesSlug}$`));
    await page.context().close();
  });
});
