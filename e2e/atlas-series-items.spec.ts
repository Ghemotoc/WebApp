/**
 * End-to-end tests for the series items in a book's Atlas (story PREMIUM-2b; Robert, 30 Nov 2026;
 * board E42 "Atlas from the series").
 *
 * What it proves:
 * - a book in a series shows "Series" and the series' name in the side menu, and each character
 *   says "From the series" or "This book only", in words;
 * - "Add from the series" lists the series characters the book doesn't use yet, and Add puts one
 *   in the book's list, labelled From the series, with "Shared with 2 books" on its sheet;
 * - "Move into the series" puts one of the book's own characters into the series;
 * - the filter shows only the book's own characters, or only the series ones;
 * - the story picker lists the series as "<name> (series)" and opens the series Atlas;
 * - the Characters page passes axe at 390, 768 and 1440 px, by day and at night, in Romanian and
 *   English.
 * Persona: adult_writer (the writer of both books).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const seriesSlug = 'cartile-sarii-e2e';
const seriesName = 'Cărțile sării e2e';
const secondBook = 'items-e2e-two';
const charactersAddress = `/plan/s/${secondBook}/characters`;

/** Removes this spec's stories and series. */
function cleanUp() {
  runSql(`
    delete from public.story_series where user_id = '${writerId}' and slug = '${seriesSlug}';
    delete from public.stories where slug like 'items-e2e-%';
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
 * The series with both books, a series character made in book 1 (Mara Rus), and one character of
 * book 2's own (Ana Bota).
 */
function seedSeries() {
  seedStory('items-e2e-one', 'Corul din salină');
  seedStory(secondBook, 'Lacul de sub Turda');
  runSql(`
    insert into public.story_series (user_id, name, slug) values ('${writerId}', '${seriesName}', '${seriesSlug}');
    insert into public.story_series_stories (series_id, story_id, user_id, position)
    select series.id, stories.id, '${writerId}', case stories.slug when 'items-e2e-one' then 1 else 2 end
    from public.story_series as series, public.stories
    where series.slug = '${seriesSlug}' and stories.slug like 'items-e2e-%';
    insert into public.story_characters (story_id, user_id, name, role, sheet, series_id)
    select stories.id, '${writerId}', 'Mara Rus', 'protagonist', '{"summary": "14, cântă alto"}',
      (select id from public.story_series where slug = '${seriesSlug}')
    from public.stories where slug = 'items-e2e-one';
    insert into public.story_characters (story_id, user_id, name, role, sheet)
    select stories.id, '${writerId}', 'Ana Bota', 'minor', '{"summary": "Salvamar la lac"}'
    from public.stories where slug = '${secondBook}';`);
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

/** One character's row in the list, found by name. */
function castRow(page: Page, name: string) {
  return (
    page
      .getByRole('list', { name: 'Characters' })
      .getByRole('listitem')
      .filter({
        has: page.getByRole('link', { name, exact: true }),
      })
      // The rows sit inside their role's item (board E22): the row is the last item holding the link.
      .last()
  );
}

test.describe('Series items in a book’s Atlas (PREMIUM-2b)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedSeries();
  });
  test.afterAll(cleanUp);

  test('the side menu names the series and each character says where it belongs', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, charactersAddress);
    await expect(page.getByRole('link', { name: seriesName }).first()).toBeVisible();
    await expect(castRow(page, 'Ana Bota').getByText('This book only')).toBeVisible();
    await expect(
      page.getByText(`1 character: 0 from ${seriesName}, 1 only in this book.`),
    ).toBeVisible();
    await page.context().close();
  });

  test('Add from the series puts Mara Rus in the book, shared with 2 books', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, charactersAddress);
    await page.getByRole('button', { name: 'Add from the series' }).click();
    const dialog = page.getByRole('dialog', { name: 'Add from the series' });
    await expect(dialog.getByText('Made in Corul din salină')).toBeVisible();
    await dialog.getByRole('button', { name: 'Add Mara Rus' }).click();
    await expect(dialog.getByText('This book already uses every series character')).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(castRow(page, 'Mara Rus').getByText('From the series')).toBeVisible();
    await page.getByRole('link', { name: 'Mara Rus', exact: true }).click();
    await expect(page.getByText('Shared with 2 books')).toBeVisible();
    await page.context().close();
  });

  test('the filter keeps only the book’s own characters, or only the series ones', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, charactersAddress);
    await page.getByText('This book only', { exact: true }).first().click();
    await expect(castRow(page, 'Ana Bota')).toBeVisible();
    await expect(castRow(page, 'Mara Rus')).toHaveCount(0);
    await page.getByText('From the series', { exact: true }).first().click();
    await expect(castRow(page, 'Mara Rus')).toBeVisible();
    await expect(castRow(page, 'Ana Bota')).toHaveCount(0);
    await page.context().close();
  });

  test('Move into the series makes Ana Bota a series character', async ({ browser }) => {
    const page = await openAsWriter(browser, charactersAddress);
    await page.getByRole('link', { name: 'Ana Bota', exact: true }).click();
    await page.getByRole('button', { name: 'Move into the series' }).click();
    await expect(page.getByText('Shared with 1 book')).toBeVisible();
    expect(
      runSql(`select (series_id is not null)::text from public.story_characters
        where name = 'Ana Bota' and user_id = '${writerId}'`),
    ).toBe('true');
    await page.context().close();
  });

  test('the story picker opens the series Atlas', async ({ browser }) => {
    const page = await openAsWriter(browser, charactersAddress);
    await page
      .getByLabel('Story', { exact: true })
      .selectOption({ label: `${seriesName} (series)` });
    await expect(page).toHaveURL(new RegExp(`/plan/series/${seriesSlug}$`));
    await page.context().close();
  });

  everyView([charactersAddress]).forEach((view) => {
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
