/**
 * A classic's page says each fact once, in a real browser and in every interface language (story
 * S1-E5-44; Oscar, 31 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "More like this" names plays once and has no two links with the same name;
 * - the source has one link and the license one, in the box of facts; the numbers beside the cover and
 *   the footer don't repeat them;
 * - nothing overlaps at 320 to 1440 px.
 * Test data: a made-up writer with one play, owned by adult_writer; removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { appPageLanguages } from '../src/lib/appPageLanguages';
import { runSql } from './support/database';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expectNoOverlaps } from './support/noOverlap';
import { expect, test } from './support/test';

const playPath = '/s/said-once-e2e-1';
const sourceUrl = 'https://standardebooks.org/ebooks/made-up/the-storm';

/** Removes this spec's play and writer. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'once2e%';
    delete from public.classic_works where story_id in
      (select id from public.stories where slug like 'said-once-e2e-%');
    delete from public.stories where slug like 'said-once-e2e-%';
    delete from public.classic_authors where slug = 'mara-testescu-e2e';`);
}

/** One play, marked with the genre "plays" and a mood, from a source whose license we know. */
function seedPlay() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, slug, birth_year, died_year)
      values ('Mara Testescu', 'mara-testescu-e2e', 1850, 1901);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      genre_slugs, mood_slugs, completion_status, rating, first_published_at,
      last_chapter_published_at, classic_author_id)
    select profiles.id, 'said-once-e2e-1', 'The storm e2e', 'Two sisters wait for a boat.', 'en',
      (select id from public.categories where slug = 'plays'), array['plays'], array['sad'],
      'completed', 'all_ages', now(), now(), classic_authors.id
    from public.profiles cross join public.classic_authors
    where profiles.handle = 'adult_writer' and classic_authors.slug = 'mara-testescu-e2e';
    insert into public.classic_works
      (story_id, kind, original_language, source_title, source_url, added_by_user_id)
    select id, 'play', 'en', 'The Storm (made-up edition)', '${sourceUrl}', user_id
    from public.stories where slug = 'said-once-e2e-1';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'once2e01', 1, 'Act I', 'Text.', 1, 'published', 'Act I', 'Text.', 1, now()
    from public.stories where slug = 'said-once-e2e-1';`);
}

/** Opens the play as a visitor whose browser reads in one language. */
async function openPlay(browser: Browser, language: string): Promise<Page> {
  const page = await (await browser.newContext({ locale: language })).newPage();
  await page.goto(playPath);
  await expect(page.locator('html')).toHaveAttribute('lang', language);
  return page;
}

test.describe('a classic’s page says each fact once (S1-E5-44)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    openReleasedLanguages();
    seedPlay();
  });
  test.afterAll(() => {
    cleanUp();
    closeReleasedLanguages();
  });

  for (const language of appPageLanguages) {
    test(`plays, the source and the license are named once (${language})`, async ({ browser }) => {
      const page = await openPlay(browser, language);
      // Step 1: the two lists it belongs to, "Sad plays and scripts" and "Plays and scripts".
      const links = page.locator('section[aria-labelledby="story-more-heading"] a');
      await expect(links).toHaveCount(2);
      const names = await links.allInnerTexts();
      expect(new Set(names).size).toBe(names.length);
      // In every language the shorter name is the form's words, with no colon and genre after them.
      expect(names[1]).not.toContain(':');
      // Step 2: one link to the source and one to its license, and no second mention of either.
      await expect(page.locator(`a[href="${sourceUrl}"]`)).toHaveCount(1);
      await expect(page.locator('a[href*="creativecommons.org"]')).toHaveCount(1);
      const wholePage = await page.locator('body').innerText();
      expect(wholePage.match(/licen[scçțz]|lisens|lizenz/gi) ?? []).toHaveLength(1);
      expect(wholePage).not.toContain('Standard Ebooks');
      await page.context().close();
    });
  }

  test('nothing overlaps on a phone, a tablet and a computer', async ({ browser }) => {
    const page = await openPlay(browser, 'en');
    for (const width of [320, 390, 768, 1024, 1440]) {
      await page.setViewportSize({ width, height: 900 });
      await expectNoOverlaps(page, `${playPath} at ${width} px`);
    }
    await page.context().close();
  });
});
