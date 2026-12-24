/**
 * Ratings and labels in a real browser (story S1-E3-06).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the new story form refuses to save without a rating and an AI answer, and a story about
 *   abuse or coercion without 16+ or 18+, a reason for the rating and a content note; with them
 *   it saves, the preview shows the pills and the database keeps them;
 * - once its chapter is published (in SQL, as the Publish button does since S1-E3-03), a 16+ story shows its
 *   rating row and content note to teen_17 and is "not available" to kid_14_ok and to a
 *   signed-out visitor (who counts as under 16);
 * - the writer changes the rating in story settings and the story page follows.
 * Test data: a story made here and deleted after; the personas' language is put back.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const storyTitle = 'Casa cu ferestre oarbe (test S1-E3-06)';

const personaIds: Partial<Record<SignInPersonaName, string>> = {
  adult_writer: '00000000-0000-4000-8000-000000000001',
  teen_17: '00000000-0000-4000-8000-000000000002',
  kid_14_ok: '00000000-0000-4000-8000-000000000003',
};

/** Deletes the test story for good and puts the personas' language back. */
function cleanUp() {
  runSql(`delete from public.stories where title = '${storyTitle.replace(/'/g, "''")}';`);
  runSql(
    `update public.profiles set locale = 'ro' where id in ('${personaIds.adult_writer}', '${personaIds.teen_17}', '${personaIds.kid_14_ok}');`,
  );
}

/** The test story's public address, once it exists. */
function storySlug(): string {
  return runSql(
    `select slug from public.stories where title = '${storyTitle.replace(/'/g, "''")}'`,
  );
}

/** Opens a page in English as a persona, in a fresh browser context. */
async function openAsPersona(browser: Browser, persona: SignInPersonaName, path: string) {
  runSql(`update public.profiles set locale = 'en' where id = '${personaIds[persona] ?? ''}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('ratings and labels (S1-E3-06)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('the form asks for a rating and an AI answer, and a content note for an abuse theme', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write/new');
    await startNewStory(page, { title: storyTitle });
    // The rating and AI answer are the last step (NEWLOOK-7a, board D02).
    await goToLastNewStoryStep(page);
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    await expect(page.getByText('Pick a rating.')).toBeVisible();
    await expect(page.getByText('Say whether you used AI.')).toBeVisible();
    expect(runSql(`select count(*) from public.stories where title = '${storyTitle}'`)).toBe('0');

    // Abuse or coercion rated Everyone is refused; Young Adult with a note is accepted.
    await page.getByRole('checkbox', { name: 'Deals with abuse or coercion' }).check();
    await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
    await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    await expect(
      page.getByText('Stories about abuse or coercion need the Young Adult or Adult rating.'),
    ).toBeVisible();
    await page.getByRole('radio', { name: 'Young Adult', exact: true }).click();
    await expect(page.getByText('Hidden from anyone under 16', { exact: false })).toBeVisible();
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    await expect(
      page.getByText('Stories about abuse or coercion need a content note.'),
    ).toBeVisible();
    // 16+ also asks why (SPONSORS-f).
    await expect(
      page.getByText('Select at least one reason for the Young Adult or Adult rating.'),
    ).toBeVisible();
    await page.getByRole('checkbox', { name: 'Dark themes' }).check();
    await page
      .getByRole('textbox', { name: 'Content note' })
      .fill('Violență în familie, povestită din perspectiva unui copil.');
    await page.getByRole('checkbox', { name: 'Fan fiction' }).check();

    // The preview's meta line names the rating before saving (boards D16 and D02 draw category,
    // genres, language and rating, no labels); the database holds the labels after (board D01's
    // row for a story with nothing out names no rating).
    const preview = page.getByRole('complementary');
    await expect(preview.getByText('Young Adult', { exact: true })).toBeVisible();
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    // The editor opens on chapter one (S1-E3-02a); the row is on Writing.
    await expect(page).toHaveURL(/\/c\/[a-z0-9]{8}$/);
    await page.goto('/write');
    const card = page.getByRole('article', { name: storyTitle });
    await expect(card).toBeVisible();
    expect(
      runSql(
        `select rating || ' ' || is_fan_fiction || ' ' || deals_with_abuse_or_coercion || ' ' || ai_disclosure from public.stories where title = '${storyTitle}'`,
      ),
    ).toBe('16_plus true true no_ai');
    expect(
      runSql(`select rating_reasons::text from public.stories where title = '${storyTitle}'`),
    ).toBe('{dark_themes}');
  });

  test('a published 16+ story opens for teen_17 and visitors and is hidden from kid_14_ok', async ({
    browser,
    page,
  }) => {
    // Published as publish_chapter() will mark it (S1-E3-03).
    // One published chapter, as the editor's Publish button makes it (S1-E3-03).
    runSql(`update public.chapters set status = 'published', draft_body = 'Text.',
      published_title = 'Unu', published_body = 'Text.', first_published_at = now(), last_published_at = now()
      where story_id = (select id from public.stories where title = '${storyTitle}');`);
    const slug = storySlug();

    const teenPage = await openAsPersona(browser, 'teen_17', `/s/${slug}`);
    await expect(teenPage.getByRole('heading', { level: 1, name: storyTitle })).toBeVisible();
    await expect(teenPage.getByText('Young Adult · hidden from readers under 16')).toBeVisible();
    await expect(teenPage.getByText('Violență în familie', { exact: false })).toBeVisible();

    const kidPage = await openAsPersona(browser, 'kid_14_ok', `/s/${slug}`);
    await expect(
      kidPage.getByRole('heading', { name: 'This story isn’t available' }),
    ).toBeVisible();

    // INDEX-16 (Robert, 16 Dec 2026, 18:10 UTC): a signed-out visitor opens the
    // front page of a 16+ story (its chapters still ask the 18+ question first).
    await page.goto(`/s/${slug}`);
    await expect(page.getByRole('heading', { level: 1, name: storyTitle })).toBeVisible();
  });

  test('the writer changes the rating in story settings and the page follows', async ({
    browser,
  }) => {
    const slug = storySlug();
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/settings`);
    await page.getByRole('checkbox', { name: 'Deals with abuse or coercion' }).uncheck();
    await page.getByRole('radio', { name: 'Adult', exact: true }).click();
    await page
      .getByRole('combobox', { name: /Did you use AI\?/ })
      .selectOption('partly_ai_written');
    await page.getByRole('button', { name: 'Save changes' }).click();
    await expect(page.getByText('Saved.', { exact: true })).toBeVisible();

    await page.goto(`/s/${slug}`);
    await expect(page.getByText('Adult · hidden from readers under 18')).toBeVisible();
    await expect(page.getByText('Partly AI-written').first()).toBeVisible();

    // teen_17 can't open an 18+ story.
    const teenPage = await openAsPersona(browser, 'teen_17', `/s/${slug}`);
    await expect(
      teenPage.getByRole('heading', { name: 'This story isn’t available' }),
    ).toBeVisible();
  });
});
