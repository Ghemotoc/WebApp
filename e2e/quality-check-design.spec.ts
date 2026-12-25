/**
 * The design repairs of the quality check of 25 Dec 2026, in a real browser (story S1-E3-23;
 * Sasha, DESIGN, 25 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - every step of a new story has one visible heading, and step 3 draws the cover's preview once,
 *   on a phone and on a computer;
 * - before a rating is picked the line under it doesn't say that anyone can read the story;
 * - Relationships with none yet shows one line, not the switches, key and colours of an empty map;
 * - on a phone the empty Characters box is no taller than its words need;
 * - a forum names its category once, in the way back, and says nothing about threads it hasn't;
 * - on staff Users the search field and its button share their bottom edge.
 * The Story world and the Characters page have theirs in atlas-bible and atlas-characters.
 * Test data: two characters of the seed story "Stația meteo", deleted at the end.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { goToNewStoryStep, startNewStory } from './support/newStoryWizard';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';

/** Removes the characters this spec made and puts the writer's language back. */
function cleanUp() {
  runSql(`delete from public.story_characters where story_id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Opens a page in English as a persona, at a width. */
async function openAs(
  browser: Browser,
  persona: 'adult_writer' | 'moderator',
  path: string,
  width: number,
) {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** The big headings of the open step that a person can see. */
function stepHeading(page: Page, name: string) {
  return page.getByRole('form').getByRole('heading', { level: 2, name, exact: true });
}

test.describe('design repairs of the quality check (S1-E3-23)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  });
  test.afterAll(cleanUp);

  for (const width of [390, 1440]) {
    test(`at ${width} px each step of a new story has its heading and one preview`, async ({
      browser,
    }) => {
      const page = await openAs(browser, 'adult_writer', '/write/new', width);
      await startNewStory(page, { title: 'The Salt Road', category: 'Fiction' });

      // Step 3: the heading, and the drawn preview once: in the form or beside it, never both.
      await goToNewStoryStep(page, 'Cover');
      await expect(stepHeading(page, 'Cover')).toBeVisible();
      const inForm = page.getByRole('img', { name: /^Cover preview:/ });
      const beside = page.getByRole('complementary', { name: 'Preview' });
      await expect(inForm).toBeVisible({ visible: width < 1200 });
      await expect(beside).toBeVisible({ visible: width >= 1200 });

      // Steps 4 and 5: the heading again, and no promise about readers before a rating is picked.
      await goToNewStoryStep(page, 'Who can read it');
      await expect(stepHeading(page, 'Who can read it')).toBeVisible();
      await goToNewStoryStep(page, 'Labels, rating and AI');
      await expect(stepHeading(page, 'Labels, rating and AI')).toBeVisible();
      await expect(page.getByText('Readers see the rating first.')).toBeVisible();
      await expect(page.getByText('Anyone can find and read it', { exact: false })).toHaveCount(0);
      await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
      await expect(page.getByText('Anyone can find and read it', { exact: false })).toBeVisible();
      await page.context().close();
    });
  }

  test('Relationships with none yet shows one line and the button', async ({ browser }) => {
    runSql(`insert into public.story_characters (story_id, user_id, name)
      values ('${storyId}', '${writerId}', 'Ana'), ('${storyId}', '${writerId}', 'Matei');`);
    const page = await openAs(browser, 'adult_writer', `/plan/s/${slug}/connections`, 1440);
    await expect(page.getByText('No relationships yet.')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Add a relationship' })).toBeVisible();
    await expect(page.getByText('Family tree', { exact: true })).toBeVisible();
    await expect(page.getByText('No relationships to draw yet.')).toHaveCount(0);
    await expect(page.getByText('Category colors', { exact: true })).toHaveCount(0);
    await expect(page.getByRole('heading', { level: 2, name: 'Relationships' })).toHaveCount(0);
    await page.context().close();
  });

  test('on a phone the empty Characters box is only as tall as its words', async ({ browser }) => {
    cleanUp();
    runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
    const page = await openAs(browser, 'adult_writer', `/plan/s/${slug}/characters`, 390);
    const box = page.getByText('No characters yet').locator('..');
    await expect(box).toBeVisible();
    expect((await box.boundingBox())?.height).toBeLessThan(220);
    await page.context().close();
  });

  test('a forum says its category once and counts only threads that exist', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/forums/first-chapters', 1440);
    const header = page.locator('header').filter({ has: page.getByRole('heading', { level: 1 }) });
    await expect(header.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(header.getByText(/^0 threads/)).toHaveCount(0);
    await expect(header.getByText('Writing craft')).toHaveCount(1);
    await page.context().close();
  });

  test('on staff Users the search field and Search share their bottom edge', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'moderator', '/staff/users', 1440);
    const form = page.getByRole('search');
    const field = await form.locator('#users-search').boundingBox();
    const button = await form.getByRole('button').boundingBox();
    expect(field?.height).toBe(44);
    expect(button?.height).toBe(44);
    expect((field?.y ?? 0) + 44).toBeCloseTo((button?.y ?? 0) + 44, 0);
    await page.context().close();
  });
});
