/**
 * Tags, genres and moods in every interface language, in a real browser (story S1-E18-16; Robert,
 * 23 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - Staff › Tags › Languages counts what a closed language lacks, saves a typed name, takes a
 *   filled-in list, says which name another tag has already and refuses a list of another language;
 * - an admin can't open a language while names are missing, and reads how many;
 * - a reader who picks Swedish sees a genre and a tag in Swedish, and the address stays the same;
 * - the Languages view passes axe at 390, 768 and 1440 px, by day and at night, ro and en.
 * Test data: a story of the spec's own by adult_writer and Swedish names, removed afterwards.
 * Swedish is opened by SQL and closed again; the workers run one at a time. The real Swedish names
 * (S1-E18-05) are put aside in the schema e2e_names while the spec runs, and come back afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const slug = 'names-e2e-story';

/** Puts the real Swedish names aside. A run that broke off left them there already: they stay. */
function keepSwedishNames() {
  runSql(`create schema if not exists e2e_names;
    create table if not exists e2e_names.tags as
      select * from public.tag_names where language_code = 'sv';
    create table if not exists e2e_names.genres as
      select slug, names ->> 'sv' as name from public.genres where names ? 'sv';
    create table if not exists e2e_names.moods as
      select slug, names ->> 'sv' as name from public.moods where names ? 'sv';`);
}

/** Puts the real Swedish names back, for the specs that run after this one. */
function returnSwedishNames() {
  runSql(`insert into public.tag_names select * from e2e_names.tags;
    update public.genres set names = genres.names || jsonb_build_object('sv', kept.name)
      from e2e_names.genres as kept where kept.slug = genres.slug;
    update public.moods set names = moods.names || jsonb_build_object('sv', kept.name)
      from e2e_names.moods as kept where kept.slug = moods.slug;
    drop table e2e_names.tags, e2e_names.genres, e2e_names.moods;
    drop schema e2e_names;`);
}

/** Removes the story and every Swedish name, and closes Swedish. */
function cleanUp() {
  runSql(`update public.languages set status = 'closed' where code = 'sv';
    delete from public.staff_languages where language_code = 'sv';
    delete from public.chapters where code = 'namese2e';
    delete from public.stories where slug = '${slug}';
    delete from public.tag_names where language_code = 'sv';
    update public.genres set names = names - 'sv';
    update public.moods set names = moods.names - 'sv';
    update public.profiles set locale = 'ro' where handle in ('admin', 'moderator', 'owner');`);
}

/** A readable romance with the tag Love. */
function seedStory() {
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, genre_slugs, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${slug}', 'Letters by the sea', 'x', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages',
      array['romance'], now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'namese2e', 1, 'One', 'x', 1, 'published', 'One', 'Text.', 1, now()
    from public.stories where slug = '${slug}';
    select public.set_story_tags(id, user_id, array['Love']) from public.stories where slug = '${slug}';`);
}

/** Opens a page as a staff persona, in English. */
async function openAsStaff(browser: Browser, persona: 'admin' | 'moderator', address: string) {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** Loads a CSV list on the Languages view. */
async function loadList(page: Page, text: string) {
  await page.getByLabel('Load a filled-in list (CSV)').setInputFiles({
    name: 'names.csv',
    mimeType: 'text/csv',
    buffer: Buffer.from(text),
  });
}

test.describe('Names in every language (S1-E18-16)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    keepSwedishNames();
    cleanUp();
    seedStory();
  });
  test.afterAll(() => {
    cleanUp();
    returnSwedishNames();
  });

  test('a moderator types a Swedish name and loads a list of names', async ({ browser }) => {
    const page = await openAsStaff(browser, 'moderator', '/staff/tags/languages');
    await page.getByLabel('Language of the names').selectOption('sv');
    await expect(
      page.getByText(/^\d+ names are missing\. Tags: \d+, genres: 173, moods: 12\./),
    ).toBeVisible();

    await page.getByLabel('Sad', { exact: true }).fill('Sorglig');
    await page.getByRole('button', { name: 'Save the names' }).click();
    await expect(page.getByText('1 name saved.')).toBeVisible();
    await expect(page.getByText(/genres: 173, moods: 11\./)).toBeVisible();

    await loadList(
      page,
      'kind,key,English,Romanian,Swedish\ngenre,romance,Romance,Romantic,Romantik\n' +
        'tag,love,Love,Dragoste,Kärlek\ntag,family,Family,Familie,Kärlek\n',
    );
    await expect(page.getByText('2 names saved.')).toBeVisible();
    await expect(
      page.getByText('“Kärlek” is already the name of the tag Love.', { exact: false }),
    ).toBeVisible();

    await loadList(page, 'kind,key,English,Romanian,Danish\ntag,family,Family,Familie,Familie\n');
    await expect(
      page.getByText('The last column of this file isn’t Swedish.', { exact: false }),
    ).toBeVisible();
  });

  test('an admin reads how many names are missing when they open Swedish', async ({ browser }) => {
    runSql(`insert into public.staff_languages (user_id, language_code)
      select id, 'sv' from public.profiles where handle = 'moderator' on conflict do nothing;`);
    const page = await openAsStaff(browser, 'admin', '/staff/settings#markets');
    const swedish = page.getByRole('listitem').filter({ hasText: 'Status of Swedish' });
    await swedish.getByRole('radio', { name: 'Open', exact: true }).click();
    await expect(
      page.getByText(/^\d+ tags, genres and moods have no name in this language\./),
    ).toBeVisible();
  });

  test('a reader who picks Swedish sees the genre and the tag in Swedish', async ({ browser }) => {
    runSql(`update public.languages set status = 'open' where code = 'sv';`);
    const context = await browser.newContext();
    await context.addInitScript((key) => localStorage.setItem(key, 'sv'), LANGUAGE_STORAGE_KEY);
    const page = await context.newPage();
    await page.goto('/discover/g/romance');
    await expect(page.getByRole('heading', { level: 1 })).toContainText('Romantik');
    await expect(page).toHaveURL(/\/discover\/g\/romance$/);
    await page.goto(`/s/${slug}`);
    await expect(page.getByRole('link', { name: 'Kärlek' }).first()).toBeVisible();
  });

  for (const view of everyView(['/staff/tags/languages'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      await useSessionInBrowser(page.context(), (await signInPersona('owner')).session);
      await checkScreen(page, view);
    });
  }
});
