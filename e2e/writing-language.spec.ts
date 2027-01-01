/**
 * The language of every box a writer types in, in a real browser (S1-E3-29): the browser's
 * spell-check follows it, so a Romanian story written on the English site isn't marked wrong.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, on the English site with a Romanian story:
 * - story settings, a recipe chapter and the Story Atlas give their boxes the story's language, and
 *   the page itself stays English.
 * The parts themselves are tested in src/lib/writing-language.test.tsx.
 * Test data: the seed story "Stația meteo" (adult_writer) gets a recipe chapter, deleted after.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const recipeCode = 'lang0329';

/** Removes the chapter and puts the writer's site language back. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${recipeCode}';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Opens a page of the English site as the story's writer. */
async function openAsWriter(browser: Browser, path: string): Promise<Page> {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('the language of the boxes a writer types in (S1-E3-29)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    runSql(`update public.profiles set locale = 'en' where id = '${writerId}';
      insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, layout, draft_layout_fields)
      values ('${storyId}', '${writerId}', '${recipeCode}', 1, 'Supă', 'Fierbe apa.', 2, 'recipe',
        '{"steps": [{"text": "Fierbe apa."}], "tips": ["Pune sare."]}');`);
  });
  test.afterAll(cleanUp);

  test('story settings follow the story’s language', async ({ browser }) => {
    const page = await openAsWriter(browser, `/write/s/${slug}/settings`);
    const blurb = page.locator('#story-blurb');
    await expect(blurb).toHaveAttribute('lang', 'ro');
    await expect(page.locator('#story-title')).toHaveAttribute('lang', 'ro');
    await expect(page.locator('html')).toHaveAttribute('lang', 'en');
  });

  test('a recipe’s steps and tips are in the story’s language', async ({ browser }) => {
    const page = await openAsWriter(browser, `/write/s/${slug}/c/${recipeCode}`);
    for (const name of ['Step 1', 'Tip 1', 'The story behind it']) {
      await expect(page.getByRole('textbox', { name })).toHaveAttribute('lang', 'ro');
    }
    // A time is a number, so it has no language.
    await expect(page.locator('input[inputmode="numeric"][lang]')).toHaveCount(0);
  });

  test('the Story Atlas is written in the story’s language', async ({ browser }) => {
    const page = await openAsWriter(browser, `/plan/s/${slug}/ideas`);
    await expect(page.getByRole('main').getByRole('textbox').first()).toHaveAttribute('lang', 'ro');
  });
});
