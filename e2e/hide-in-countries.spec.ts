/**
 * Hiding a story in chosen countries, in a real browser (bundle COUNTRY-1; Robert, 21 Nov 2026;
 * boards D07 Where it shows and B11 the reader's page).
 *
 * What it proves:
 * - the writer finds "Where it shows" in the story's settings, adds Moldova from "Add a country",
 *   sees it as a pressed chip and saves;
 * - a reader connecting from Moldova gets "Sorry, this book isn't available in your country" on a
 *   chapter, with the way home and to search, and no part of its text; the book page still opens
 *   for them, with the notice in place of the read button (COUNTRY-3, Robert, 28 Nov 2026);
 * - the same reader connecting from Sweden reads the chapter;
 * - a visitor whose country arrives late reads the chapter without a reload; when it doesn't arrive
 *   at all, the page says "Try again" and shows no text, and a book open everywhere still opens
 *   (S1-E5-51);
 * - the page has no serious axe issue at phone and desktop width, by day and at night.
 * The database rules (who may set it, lists, the Library, old or forged tokens, classics) are in
 * supabase/tests/database/393-hide-in-countries.test.sql.
 * How the country is faked: the local Pages Functions read the X-Fake-Country header
 * (server/pages-functions-plugin.ts) and sign it with the e2e secret, which this spec puts in Vault.
 * Test data: the seed's adult_writer and teacher, reading in English, and one chapter this spec
 * adds to the seed story "Stația meteo" and removes afterwards; the story's countries are put back.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const seedStoryId = '00000000-0000-4000-9000-000000000001';
const writerId = '00000000-0000-4000-8000-000000000001';
const storySlug = 'statia-meteo-seed01';
const chapterCode = 'countrye';
// The first paragraph is what a visitor reads; the second needs an account (S1-E4-04).
const chapterTeaser = 'Gara era goală.';
const chapterText = 'Trenul de noapte trece granița fără să oprească.';

/** Puts back what this spec changed: the chapter and the story's countries. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${chapterCode}';
    update public.stories set hidden_in_countries = '{}', first_published_at = null,
      last_chapter_published_at = null where id = '${seedStoryId}';`);
}

/** Adds a published chapter to the seed story, and the local signing secret (as 028 does). */
function setUp() {
  runSql(`select vault.create_secret('local-e2e-signup-secret', 'signup_context_secret')
      where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
    select vault.update_secret(id, 'local-e2e-signup-secret') from vault.secrets where name = 'signup_context_secret';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    values ('${seedStoryId}', '${writerId}', '${chapterCode}', 92, 'Granița', 'x', 8, 'published',
      'Granița', E'${chapterTeaser}\\n\\n${chapterText}', 11, now());
    update public.stories set first_published_at = now()
    where id = '${seedStoryId}' and first_published_at is null;`);
}

/** Opens a page as a seed persona reading in English, connecting from a country. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  path: string,
  options: { country: string; width?: number },
) {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({
    viewport: { width: options.width ?? 1440, height: 900 },
    extraHTTPHeaders: { 'X-Fake-Country': options.country },
  });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('hide a story in chosen countries (COUNTRY-1)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    setUp();
  });
  test.afterAll(cleanUp);

  test('the writer hides the story in Moldova from Where it shows', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', `/write/s/${storySlug}/settings`, {
      country: 'RO',
    });
    await expect(page.getByRole('group', { name: 'Where it shows' })).toBeVisible();
    await page.getByLabel('Add a country').selectOption('MD');
    const chosen = page.getByRole('group', { name: 'Countries where this story is hidden' });
    await expect(chosen.getByRole('button', { name: 'Moldova' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    await page.getByRole('button', { name: 'Save changes' }).click();
    await expect(page.getByText('Saved.', { exact: true })).toBeVisible();
    await page.context().close();
  });

  test('a reader connecting from Moldova is told the page is not available here', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'teacher', `/s/${storySlug}/${chapterCode}`, {
      country: 'MD',
      width: 390,
    });
    await expect(
      page.getByRole('heading', { name: 'This book isn’t available in this country' }),
    ).toBeVisible();
    await expect(page.getByText('Search for another story or go home.')).toBeVisible();
    await expect(page.getByText(chapterText)).toHaveCount(0);
    await expect(page.getByRole('link', { name: 'Search stories' })).toBeVisible();
    // COUNTRY-3: the book page opens, with the notice where the read button was.
    await page.goto(`/s/${storySlug}`);
    await expect(page.getByRole('heading', { name: 'Stația meteo', level: 1 })).toBeVisible();
    await expect(
      page.getByRole('status').filter({ hasText: 'This book isn’t available in this country' }),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Start reading' })).toHaveCount(0);
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await page.context().close();
  });

  test('the same reader connecting from Sweden reads the chapter', async ({ browser }) => {
    const page = await openAs(browser, 'teacher', `/s/${storySlug}/${chapterCode}`, {
      country: 'SE',
    });
    await expect(page.getByText(chapterText)).toBeVisible();
    await page.context().close();
  });

  test('a visitor whose country arrives late reads the chapter without a reload', async ({
    browser,
  }) => {
    const context = await browser.newContext({
      locale: 'en-US',
      extraHTTPHeaders: { 'X-Fake-Country': 'SE' },
    });
    const page = await context.newPage();
    // Longer than the 400 ms a request waits for the country, shorter than the chapter's 5 seconds.
    await page.route('**/api/signup-context', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 2000));
      await route.continue();
    });
    await page.goto(`/s/${storySlug}/${chapterCode}`);
    await expect(page.getByText(chapterTeaser)).toBeVisible();
    await context.close();
  });

  test('without a country a visitor is asked to try again, and only for this book', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'en-US' });
    const page = await context.newPage();
    await page.route('**/api/signup-context', (route) => route.abort());
    await page.goto(`/s/${storySlug}/${chapterCode}`);
    await expect(page.getByText('Couldn’t load this chapter. Try again.')).toBeVisible();
    await expect(page.getByText(chapterTeaser)).toHaveCount(0);
    // The same chapter once the book is open everywhere: no country needed.
    runSql(`update public.stories set hidden_in_countries = '{}' where id = '${seedStoryId}';`);
    await page.reload();
    await expect(page.getByText(chapterTeaser)).toBeVisible();
    runSql(`update public.stories set hidden_in_countries = '{MD}' where id = '${seedStoryId}';`);
    await context.close();
  });

  for (const view of [
    { address: `/s/${storySlug}/${chapterCode}`, width: 390, theme: 'night' },
    { address: `/s/${storySlug}`, width: 1440, theme: 'light' },
  ] as const) {
    test(`no serious axe issue on the B11 page at ${view.width} px, ${view.theme}`, async ({
      browser,
    }) => {
      const context = await browser.newContext({ extraHTTPHeaders: { 'X-Fake-Country': 'MD' } });
      await useSessionInBrowser(context, (await signInPersona('teacher')).session);
      const page = await context.newPage();
      await checkScreen(page, { ...view, language: 'en' });
      await expect(
        page.getByText('This book isn’t available in this country').first(),
      ).toBeVisible();
      await context.close();
    });
  }
});
