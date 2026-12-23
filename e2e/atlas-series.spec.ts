/**
 * End-to-end tests for a writer's series (story PREMIUM-2a; Robert, 30 Nov 2026; boards E39 Make
 * a series, E40 Series Atlas, B20 the reader's series page).
 *
 * What it proves:
 * - from the Atlas list, Make a series suggests the old plans' series name with both books ticked,
 *   and Next makes the series and opens its Atlas, books in order, with no plan notice (V87,
 *   Robert, 12 Dec 2026: no "Free while we test" on a member page);
 * - Earlier and Later change the order (and so the order readers see);
 * - the reader's series page lists the books; a reader of 15 never sees the 16+ book; the second
 *   book's story page says "Book 2 of …";
 * - the series Atlas and the reader's page pass axe at 390, 768 and 1440 px, by day and at night,
 *   in Romanian and English.
 * Personas: adult_writer (the writer), teen_17 (an adult reader is not needed: the writer reads
 * their own page), kid_14_ok (15 this year).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const seriesSlug = 'cartile-minei-e2e';
const seriesAddress = `/plan/series/${seriesSlug}`;
const readerAddress = `/series/${seriesSlug}`;

/** Removes this spec's stories and series. */
function cleanUp() {
  runSql(`
    delete from public.story_series where user_id = '${writerId}';
    delete from public.stories where slug like 'series-e2e-%';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** One of the writer's stories with a published chapter and an old plan naming "Salt Mine". */
function seedStory(storySlug: string, title: string, rating: string, chapterCode: string) {
  runSql(`
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${writerId}', '${storySlug}', '${title}', 'Un cor sub pământ.', 'ro',
      (select id from public.categories where slug = 'fiction'), '${rating}', now());
    insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
    select id, user_id, '${chapterCode}', 1, 'published', 'Unu', 'Text sintetic.'
    from public.stories where slug = '${storySlug}';
    insert into public.story_plans (story_id, user_id, series_name)
    select id, user_id, 'Salt Mine' from public.stories where slug = '${storySlug}'
    on conflict (story_id) do update set series_name = 'Salt Mine';`);
}

/** Opens an address in English as a persona, in a fresh browser context. */
async function openAs(browser: Browser, persona: SignInPersonaName, path: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** The series' books in order, read from the database. */
function bookOrder(): string {
  return runSql(`select string_agg(stories.slug, ',' order by books.position)
    from public.story_series_stories as books join public.stories on stories.id = books.story_id`);
}

test.describe('A writer’s series (PREMIUM-2a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory('series-e2e-one', 'Corul din mină', 'all_ages', 'sere2e01');
    seedStory('series-e2e-two', 'Lacul de sub Turda', '16_plus', 'sere2e02');
  });
  test.afterAll(cleanUp);

  test('Make a series suggests the old plans’ name and Next opens the series Atlas', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/plan');
    await page.getByRole('button', { name: 'Make a series' }).click();
    const dialog = page.getByRole('dialog', { name: 'Make a series' });
    await expect(
      dialog.getByText(
        'Two plans already name this series “Salt Mine”. Both books are selected below.',
      ),
    ).toBeVisible();
    await expect(dialog.getByRole('checkbox', { name: 'Corul din mină' })).toBeChecked();
    await expect(dialog.getByRole('checkbox', { name: 'Lacul de sub Turda' })).toBeChecked();
    await dialog.getByLabel('Name of the series').fill('Cărțile minei e2e');
    await dialog.getByRole('button', { name: 'Next: what the books bring' }).click();
    await expect(page).toHaveURL(new RegExp(`${seriesAddress}$`));
    await expect(page.getByRole('heading', { level: 1, name: 'Cărțile minei e2e' })).toBeVisible();
    await expect(page.getByText('Free while we test.')).toHaveCount(0);
    await expect(page.getByText(/come with Premium/)).toHaveCount(0);
    expect(bookOrder()).toBe('series-e2e-one,series-e2e-two');
    await page.context().close();
  });

  test('Earlier moves a book up the order', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', seriesAddress);
    await page.getByRole('button', { name: 'Earlier: Lacul de sub Turda' }).click();
    await expect.poll(bookOrder).toBe('series-e2e-two,series-e2e-one');
    await page.getByRole('button', { name: 'Later: Lacul de sub Turda' }).click();
    await expect.poll(bookOrder).toBe('series-e2e-one,series-e2e-two');
    await page.context().close();
  });

  test('a reader of 15 never sees the 16+ book; the story page says Book 2', async ({
    browser,
  }) => {
    const young = await openAs(browser, 'kid_14_ok', readerAddress);
    await expect(young.getByRole('heading', { level: 1, name: 'Cărțile minei e2e' })).toBeVisible();
    await expect(young.getByRole('link', { name: 'Corul din mină', exact: true })).toBeVisible();
    await expect(young.getByText('Lacul de sub Turda')).toHaveCount(0);
    await young.context().close();
    const writer = await openAs(browser, 'adult_writer', '/s/series-e2e-two');
    await expect(writer.getByText('Book 2 of')).toBeVisible();
    await writer.getByRole('link', { name: 'Cărțile minei e2e' }).click();
    await expect(writer).toHaveURL(new RegExp(`${readerAddress}$`));
    await expect(
      writer.getByRole('link', { name: 'Lacul de sub Turda', exact: true }),
    ).toBeVisible();
    await writer.context().close();
  });

  everyView([seriesAddress, readerAddress]).forEach((view) => {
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
});
