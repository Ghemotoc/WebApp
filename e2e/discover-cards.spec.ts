/**
 * The Read page's heading and side column in a real browser (story S1-E5-12; redrawn in
 * NEWLOOK-4 to board A04 of the website new look).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a signed-in reader sees the heading "Stories, poems, plays and essays." and, in the side
 *   column, Continue reading with the story and its place ("Ch 1"); the cover opens the chapter;
 * - a writer sees the yellow Writing card with their latest draft ("Draft · 1,240 words") and
 *   "Keep writing" opens it in the editor;
 * - a visitor sees the same heading and a side column without the member's boxes;
 * - Read with the side column passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: one story of the spec's own by adult_writer with two chapters out (one a week ago,
 * one yesterday) and a draft third chapter, and teacher's place in chapter 1 three days ago; all
 * removed after. teacher's other places are moved back a month so this story is the latest.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const teacherId = '00000000-0000-4000-8000-000000000007';

/** Removes the spec's story, its chapters and teacher's place in it. */
function cleanUp() {
  runSql(`delete from public.reading_positions where chapter_id in
      (select id from public.chapters where code like 'dcarde2%');
    delete from public.library_entries where story_id in
      (select id from public.stories where slug = 'cards-e2e-far');
    delete from public.chapters where code like 'dcarde2%';
    delete from public.stories where slug = 'cards-e2e-far';
    update public.profiles set locale = 'ro' where handle in ('teacher', 'adult_writer');`);
}

/** The story, its chapters, the draft and teacher's place. */
function seedCards() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      rating, first_published_at, last_chapter_published_at)
    values ('${adultWriterId}', 'cards-e2e-far', 'Farul de pe dig', 'Un far vechi.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages',
      now() - interval '7 days', now() - interval '1 day');
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
      status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'dcarde21', 1, 'Unu', 'x', 1, 'published'::public.chapter_status, 'Unu', 'Text.', 1, now() - interval '7 days'
    from public.stories where slug = 'cards-e2e-far'
    union all
    select id, user_id, 'dcarde22', 2, 'Doi', 'x', 1, 'published'::public.chapter_status, 'Doi', 'Text.', 1, now() - interval '1 day'
    from public.stories where slug = 'cards-e2e-far';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count)
    select id, user_id, 'dcarde23', 3, 'Lumina de pe mare', 'x', 1240
    from public.stories where slug = 'cards-e2e-far';
    insert into public.library_entries (user_id, story_id, shelf)
    select '${teacherId}', id, 'reading' from public.stories where slug = 'cards-e2e-far'
    on conflict (user_id, story_id) do update set shelf = 'reading';
    update public.reading_positions set updated_at = now() - interval '30 days'
      where user_id = '${teacherId}';
    insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind, updated_at)
    select '${teacherId}', story_id, id, 80, 'computer', now() - interval '3 days'
    from public.chapters where code = 'dcarde21';`);
}

/**
 * Opens an address in English, as a persona or signed out.
 *
 * @returns the page
 */
async function openAs(browser: Browser, persona: SignInPersonaName | null, address: string) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  if (persona !== null) {
    runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
    await useSessionInBrowser(context, (await signInPersona(persona)).session);
  }
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/** The heading board A04 gives the Read page. */
const readHeading = 'Stories, poems, plays and essays.';

/** The side column's name (discover.sideLabel). */
const sideColumnName = 'Writing, reading and writers to follow';

test.describe('Read heading and side column (S1-E5-12, NEWLOOK-4)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedCards);
  test.afterAll(cleanUp);

  test('a reader carries on where they stopped from Continue reading', async ({ browser }) => {
    const page = await openAs(browser, 'teacher', '/discover');
    await expect(page.getByRole('heading', { level: 1, name: readHeading })).toBeVisible();
    const column = page.getByRole('complementary', { name: sideColumnName });
    const continueSection = column.getByRole('region', { name: 'Continue reading' });
    await expect(continueSection).toContainText('Ch 1');
    await continueSection.getByRole('link', { name: 'Farul de pe dig, Ch 1' }).click();
    await expect(page).toHaveURL(/\/s\/cards-e2e-far\/dcarde21$/);
    await page.context().close();
  });

  test('a writer keeps writing their latest draft from the Writing card', async ({ browser }) => {
    runSql(`update public.chapters set updated_at = now() - interval '30 days'
      where user_id = '${adultWriterId}' and status = 'draft' and code <> 'dcarde23';
      update public.chapters set updated_at = now() where code = 'dcarde23';`);
    const page = await openAs(browser, 'adult_writer', '/discover');
    const column = page.getByRole('complementary', { name: sideColumnName });
    const writing = column.getByRole('region', { name: 'Farul de pe dig, chapter 3' });
    await expect(writing).toContainText('1,240 words');
    await writing.getByRole('link', { name: 'Keep writing' }).click();
    await expect(page).toHaveURL(/\/write\/s\/cards-e2e-far\/c\/dcarde23$/);
    await page.context().close();
  });

  test('a visitor sees the same heading and no member boxes', async ({ browser }) => {
    const page = await openAs(browser, null, '/discover');
    await expect(page.getByRole('heading', { level: 1, name: readHeading })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Continue reading' })).toHaveCount(0);
    await expect(page.getByRole('link', { name: 'Keep writing' })).toHaveCount(0);
    await page.context().close();
  });

  for (const width of [390, 768, 1440]) {
    test(`axe: Read with the side column at ${width} px, light, en`, async ({ browser }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('teacher')).session);
      const page = await context.newPage();
      await checkScreen(page, { address: '/discover', width, theme: 'light', language: 'en' });
      await expect(page.getByRole('complementary', { name: sideColumnName })).toBeVisible();
      await context.close();
    });
  }
});
