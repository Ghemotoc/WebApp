/**
 * One story in several languages, in a real browser (bundle TRANSLATE-1b; boards TrStory,
 * TrReader and TrMissing; Robert, 16 Nov 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI (Supabase started first).
 * What it proves:
 * - a story with an English edition opens in English on an English page, with "Read in: English",
 *   "4 of 6 in English" on the chapter list, the untranslated chapters marked and "About this
 *   edition" with "One story, counted once" (board B09, user story 2.9); choosing Română
 *   opens the original and the choice is remembered for the story;
 * - in the reader the switch keeps the chapter and the paragraph, and says so (BOOKS B07, user
 *   story 2.7); a chapter the edition doesn't have yet shows
 *   "This chapter isn't in English yet" with a link to the original and to the last translated
 *   chapter;
 * - get_story_page()'s and get_chapter()'s real answers fit src/schemas/readingAnswers.ts, which
 *   the website's types and the apps' Kotlin classes come from (APPS-3b);
 * - a story in one language shows no switch at all (Robert, 16 Nov 2026, 12:23 UTC);
 * - axe in all 12 views of the story page and of the missing-chapter notice finds nothing
 *   serious and nothing scrolls sideways; no doodles on the reader's notice.
 * Test data: six chapters made in SQL on adult_writer's seed story "Stația meteo", an English
 * edition made by the writer through add_story_language(), four translated chapters made in SQL;
 * removed after.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser } from '@playwright/test';
import type { ZodType } from 'zod';
import { expect, test } from './support/test';

import { recipeFieldsSchema } from '../src/schemas/layoutFields';
import {
  chapterAnswerSchema,
  missingTranslationAnswerSchema,
  storyPageAnswerSchema,
} from '../src/schemas/readingAnswers';
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { makeTestClient, signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const oneLanguageSlug = 'the-girl-who-fixed-radios-seed02';
const writerId = '00000000-0000-4000-8000-000000000001';
const teacherId = '00000000-0000-4000-8000-000000000007';

/** A small recipe, as the editor saves it. */
const recipeJson = JSON.stringify({
  prep_minutes: 20,
  ingredients: [{ heading: 'Dough' }, { quantity: 2.5, unit: 'cups', item: 'flour' }],
  steps: [{ text: 'Mix.' }],
  allergens: ['gluten'],
});

/** The English edition's address, known once the writer has added the language. */
let editionSlug = '';

/**
 * Removes this spec's edition and chapters, the teacher's remembered language for the story and
 * puts the teacher's language back. The remembered language lives on the account
 * (remembered_places, kind story_edition), so without this a choice made in one test or run sent
 * the next one to the Romanian original.
 */
function cleanUp() {
  runSql(`delete from public.remembered_places where user_id = '${teacherId}'
      and kind = 'story_edition' and item_key = '${slug}';
    delete from public.chapters where story_id in
      (select id from public.stories where edition_of_story_id = '${storyId}');
    delete from public.chapters where story_id = '${storyId}';
    delete from public.stories where edition_of_story_id = '${storyId}';
    update public.profiles set locale = 'ro' where id = '${teacherId}';`);
}

/** Six published chapters in Romanian; the first four also in English. */
async function seedEditions() {
  cleanUp();
  // Step 1: the original's six chapters.
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select '${storyId}', '${writerId}', 'langro0' || n, n, 'Capitolul ' || n, 'x', 300,
      'published', 'Capitolul ' || n, 'Bunica notează vremea, ziua ' || n || '.', 300,
      '2026-10-09T09:00:00Z'::timestamptz + n * interval '1 day'
    from generate_series(1, 6) as n;`);
  // Step 2: the writer adds English, the way the app does.
  const { client } = await signInPersona('adult_writer');
  const { data, error } = await client.rpc('add_story_language', {
    story_slug: slug,
    language_code: 'en',
    title: 'The Weather Station',
    blurb: 'A grandmother notes the weather every morning.',
  });
  if (error !== null) throw new Error(`Could not add the language: ${error.message}`);
  editionSlug = (data as { slug: string }).slug;
  // Step 3: chapters one to four in English, each tied to its original.
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, translation_of_chapter_id)
    select edition.id, '${writerId}', 'langen0' || original.position, original.position,
      'Chapter ' || original.position, 'x', 300, 'published', 'Chapter ' || original.position,
      'Grandmother notes the weather, day ' || original.position || '.', 300,
      original.first_published_at, original.id
    from public.chapters as original, public.stories as edition
    where original.story_id = '${storyId}' and original.position <= 4
      and edition.slug = '${editionSlug}';`);
}

/** Opens a page in English as the teacher (a reader), in a fresh browser context. */
async function openAsReader(browser: Browser, path: string) {
  runSql(`update public.profiles set locale = 'en' where id = '${teacherId}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/**
 * Reads one real answer with its schema; a mismatch names the field.
 * Null means the seeded story or chapter is hidden from the visitor, so it fails too.
 */
function expectAnswerToFit(schema: ZodType, answer: { data: unknown; error: unknown }) {
  expect(answer.error).toBeNull();
  const reading = schema.safeParse(answer.data);
  expect(reading.error?.issues ?? []).toEqual([]);
}

test.describe('one story in several languages (TRANSLATE-1b)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedEditions);
  test.afterAll(cleanUp);

  test('the story opens in the page language and the reader can change it', async ({ browser }) => {
    // The Romanian address on an English page opens the English edition.
    const page = await openAsReader(browser, `/s/${slug}`);
    await expect(page).toHaveURL(`/s/${editionSlug}`);
    await expect(
      page.getByRole('heading', { level: 1, name: 'The Weather Station' }),
    ).toBeVisible();
    await expect(page.getByText('4 of 6 in English')).toBeVisible();
    await expect(page.getByText('Română only for now').first()).toBeVisible();
    // Board B09 (user story 2.9): "About this edition" and "One story, counted once" as sections.
    await expect(page.getByRole('heading', { level: 2, name: 'About this edition' })).toBeVisible();
    await expect(
      page.getByRole('heading', { level: 2, name: 'One story, counted once' }),
    ).toBeVisible();

    // The switch lists both languages; Română opens the original.
    await page.getByRole('button', { name: 'Read in: English' }).click();
    const list = page.getByRole('navigation', { name: 'Read in' });
    await expect(list.getByRole('link')).toHaveCount(2);
    // The list fades in; axe read the half-faded "Original" as low contrast now and then (#561),
    // so wait until it has stopped moving before checking it.
    await waitForAnimationsToFinish(page);
    // The open list on its own passes axe (the whole page is checked closed, in the last test).
    const listIssues = await new AxeBuilder({ page })
      .include('nav[aria-label="Read in"]')
      .withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa'])
      .analyze();
    expect(listIssues.violations).toEqual([]);
    await list.getByRole('link', { name: /Română/ }).click();
    await expect(page).toHaveURL(`/s/${slug}`);
    await expect(page.getByRole('heading', { level: 1, name: 'Stația meteo' })).toBeVisible();

    // The choice is remembered: the English address now opens the Romanian original.
    await page.goto(`/s/${editionSlug}`);
    await expect(page).toHaveURL(`/s/${slug}`);
  });

  test('the database answers fit the shapes the website and the apps read (APPS-3b)', async () => {
    // Chapter 3 of the original is laid out as a recipe, so its fields and facts are read too.
    runSql(`update public.chapters set layout = 'recipe',
      draft_layout_fields = '${recipeJson}'::jsonb, published_layout_fields = '${recipeJson}'::jsonb
      where story_id = '${storyId}' and position = 3;`);
    const visitor = makeTestClient();
    const story = (address: string) =>
      visitor.rpc('get_story_page', { story_slug: address }).then((answer) => answer);
    const chapter = (address: string, code: string) =>
      visitor
        .rpc('get_chapter', { story_slug: address, chapter_code: code })
        .then((answer) => answer);

    // The story page: the original and the English edition.
    for (const address of [slug, editionSlug]) {
      expectAnswerToFit(storyPageAnswerSchema, await story(address));
    }
    // A chapter in each language, and the recipe with its own fields.
    expectAnswerToFit(chapterAnswerSchema, await chapter(slug, 'langro02'));
    expectAnswerToFit(chapterAnswerSchema, await chapter(editionSlug, 'langen02'));
    expectAnswerToFit(chapterAnswerSchema, await chapter(slug, 'langro03'));
    // A visitor gets a recipe's teaser without its fields; a member gets the whole recipe.
    const { client: member } = await signInPersona('teacher');
    const recipe = await member.rpc('get_chapter', { story_slug: slug, chapter_code: 'langro03' });
    expectAnswerToFit(chapterAnswerSchema, recipe);
    const { layout_fields } = recipe.data as { layout_fields: unknown };
    expectAnswerToFit(recipeFieldsSchema, { data: layout_fields, error: null });
    // Chapter 5 has no English text yet.
    expectAnswerToFit(missingTranslationAnswerSchema, await chapter(editionSlug, 'langro05'));
  });

  test('changing language in the reader keeps the chapter and the paragraph (BOOKS B07)', async ({
    browser,
  }) => {
    // Chapter 2 gets twelve paragraphs in each language, so there is a place to keep.
    runSql(`update public.chapters set published_body = (select string_agg('Paragraph ' || n
        || '. Grandmother notes the weather in her notebook, early, before coffee.', chr(10) || chr(10))
        from generate_series(1, 12) as n) where code = 'langen02';
      update public.chapters set published_body = (select string_agg('Paragraful ' || n
        || '. Bunica notează vremea în caiet, devreme, înainte de cafea.', chr(10) || chr(10))
        from generate_series(1, 12) as n) where code = 'langro02';`);
    const page = await openAsReader(browser, `/s/${editionSlug}/langen02`);
    await expect(page.getByRole('heading', { level: 1, name: 'Chapter 2' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'en');
    // The reader is on paragraph 8 when they change language. The rest of the page can still be
    // drawing above it and push it down (CI, 24 Nov 2026: the page grew after the scroll and the
    // reader was on paragraph 4), so scroll again until paragraph 8 stays under the bars.
    const paragraphEight = page.locator('[data-block="8"]');
    await expect(async () => {
      await paragraphEight.evaluate((paragraph) => {
        window.scrollTo({ top: paragraph.getBoundingClientRect().top + window.scrollY - 140 });
      });
      await page.waitForTimeout(200);
      const top = await paragraphEight.evaluate(
        (paragraph) => paragraph.getBoundingClientRect().top,
      );
      expect(Math.abs(top - 140)).toBeLessThan(8);
    }).toPass();
    // The switch and the list are opened from the keyboard, not with a click: a click lets
    // Playwright scroll the control into view first, and for a control in the sticky chapter bar
    // that scroll goes to where the bar sits in the page's flow, up near the top. The reader then
    // lost the paragraph before the switch even opened (Mac debug run, 11 Dec 2026: paragraph 8
    // was first on screen, and at the first pointerdown paragraph 4 was). Focusing without a
    // scroll and pressing Enter leaves the reader where they are, as a real click would.
    const readInButton = page.getByRole('button', { name: 'Read in: English' });
    await readInButton.evaluate((button) => (button as HTMLElement).focus({ preventScroll: true }));
    await page.keyboard.press('Enter');
    // Board B07: one row per language, the one on screen ticked, its note on a second line; the
    // list says the chapter stays the same.
    const list = page.getByRole('navigation', { name: 'Read in' });
    await expect(list.getByRole('link', { name: /Română\s*·\s*Original/ })).toBeVisible();
    await expect(list.getByText('Same chapter. Remembered for this story.')).toBeVisible();
    // Something else moves the page right after the place is brought back (on a slow runner the
    // rest of the page can still be drawing): the reader must still end up on the paragraph.
    // The knock comes on the first frame the Romanian paragraph is on the page, while the
    // restore is still holding it. (Waiting for a scroll event instead was flaky: when the
    // English page already sat where the Romanian paragraph goes, the restore never scrolled,
    // and a later scroll knocked the page to the top after the restore had finished. CI,
    // 6 Dec 2026.)
    await page.evaluate((romanianAddress) => {
      function knockOnceRomanianIsDrawn() {
        const isRomanianDrawn =
          window.location.pathname === romanianAddress &&
          document.querySelector('.tmc-chapter-text[lang="ro"] [data-block="8"]') !== null;
        if (!isRomanianDrawn) {
          requestAnimationFrame(knockOnceRomanianIsDrawn);
          return;
        }
        window.scrollTo({ top: 0, behavior: 'instant' });
      }
      requestAnimationFrame(knockOnceRomanianIsDrawn);
    }, `/s/${slug}/langro02`);
    // Opened from the keyboard for the same reason as the switch above.
    await list
      .getByRole('link', { name: /Română/ })
      .evaluate((link) => (link as HTMLElement).focus({ preventScroll: true }));
    await page.keyboard.press('Enter');
    await expect(page).toHaveURL(`/s/${slug}/langro02`);
    await expect(page.getByRole('heading', { level: 1, name: 'Capitolul 2' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'ro');
    await expect(page.getByText('Still on chapter 2. Remembered for this story.')).toBeAttached();
    // The same paragraph, in Romanian, is back at the top of the screen. The reader keeps trying
    // for up to fifteen seconds while the rest of the page is still drawing (LanguageSwitchNote's
    // mostTimeToTry), so the check waits as long (CI, 10 Dec 2026: five seconds ran out first).
    const restoreTime = { timeout: 15_000 };
    await expect(page.locator('[data-block="8"]')).toBeInViewport(restoreTime);
    await expect(page.locator('[data-block="2"]')).not.toBeInViewport(restoreTime);
  });

  test('a chapter that is not translated yet points to the original', async ({ browser }) => {
    // From chapter 5 in Romanian, the switch leads to English, which stops at chapter 4.
    const page = await openAsReader(browser, `/s/${slug}/langro05`);
    await page.getByRole('button', { name: 'Read in: Română' }).click();
    await page
      .getByRole('navigation', { name: 'Read in' })
      .getByRole('link', { name: /English/ })
      .click();
    await expect(
      page.getByRole('heading', { level: 1, name: 'This chapter isn’t in English yet' }),
    ).toBeVisible();
    await expect(page.getByText(/Lia Scrie has translated chapters 1 to 4\./)).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveCount(0);
    await expectNoDoodles(page);
    await expect(page.getByRole('link', { name: 'Back to chapter 4' })).toHaveAttribute(
      'href',
      `/s/${editionSlug}/langen04`,
    );
    await page.getByRole('link', { name: 'Read chapter 5 in Română' }).click();
    await expect(page).toHaveURL(`/s/${slug}/langro05`);
    // User story 2.8: reading the original doesn't change the choice, which stays English.
    expect(
      await page.evaluate((key) => localStorage.getItem(key), 'story-reading-language'),
    ).toContain('"en"');
  });

  test('a story in one language shows no switch', async ({ browser }) => {
    runSql(`delete from public.chapters where story_id =
      (select id from public.stories where slug = '${oneLanguageSlug}');`);
    const page = await openAsReader(browser, `/s/${oneLanguageSlug}`);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('button', { name: /Read in/ })).toHaveCount(0);
    await expect(page.getByText('About this edition')).toHaveCount(0);
  });

  test('the story page and the notice pass axe in all 12 views', async ({ browser }) => {
    test.setTimeout(300_000);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const addresses = [`/s/${editionSlug}`, `/s/${editionSlug}/langro05`];
    for (const view of everyView(addresses)) {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${teacherId}';`);
      const page = await context.newPage();
      // The remembered language keeps the English edition on screen on a Romanian page too.
      await page.addInitScript(
        ([firstSlug]) => {
          localStorage.setItem('story-reading-language', JSON.stringify({ [firstSlug]: 'en' }));
        },
        [slug] as const,
      );
      await test.step(`axe at ${view.width} px, ${view.theme}, ${view.language}`, async () => {
        await checkScreen(page, view);
        // The story page shows the English edition's switch; the notice (board B08, no chapter
        // bar) shows its heading, which names English in either interface language.
        const englishOnScreen = view.address.endsWith('/langro05')
          ? page.getByRole('heading', { level: 1 })
          : page.getByRole('button', { name: /English/ }).first();
        await expect(englishOnScreen).toBeVisible();
      });
      await page.close();
    }
  });
});
