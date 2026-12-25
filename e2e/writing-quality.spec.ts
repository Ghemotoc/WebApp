/**
 * What the quality check of 25 Dec 2026 found on the writing pages, in a real browser (story
 * S1-E3-22).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a list of tags pasted in the new story form becomes one tag for each name;
 * - in the editor, a sum keeps its asterisks, the chapter list takes the new title once it is
 *   saved, the preview draws the text in the story font, starting where the title starts, and
 *   Schedule opens the dialog on Later after Publish opened it on Now.
 * Test data: a chapter of the seed story "Stația meteo", deleted at the end.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { editorSaveStatus } from './support/chapterEditor';
import { runSql } from './support/database';
import { startNewStory } from './support/newStoryWizard';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';

/** Removes the chapters this spec made and puts the writer's language back. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Opens a page in English as adult_writer. */
async function openAsWriter(browser: Browser, path: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('writing pages, quality check (S1-E3-22)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('a pasted list of tags becomes one tag for each name', async ({ browser }) => {
    const page = await openAsWriter(browser, '/write/new');
    await startNewStory(page, { title: 'The Salt Road' });
    const field = page.getByRole('textbox', { name: /^Tags/ });
    await field.focus();
    // A real paste event: the field reads the list from the clipboard's text.
    await field.evaluate((input) => {
      const clipboardData = new DataTransfer();
      clipboardData.setData('text', 'smugglers, salt road, ');
      input.dispatchEvent(
        new ClipboardEvent('paste', { clipboardData, bubbles: true, cancelable: true }),
      );
    });
    await expect(page.getByRole('button', { name: 'Remove tag smugglers' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Remove tag salt road' })).toBeVisible();
    await expect(field).toHaveValue('');
  });

  test('the editor keeps a sum, names the chapter in the list and previews as the reader', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, '/write');
    const card = page.getByRole('article', { name: 'Stația meteo' });
    await card.getByRole('button', { name: 'Write chapter one' }).click();
    await page.getByRole('textbox', { name: 'Chapter title' }).fill('Sums');
    await page.getByRole('textbox', { name: 'Chapter text' }).click();
    await page.keyboard.type('She wrote 7 * 8 * 9 on the *wall* again.');
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    expect(runSql(`select draft_body from public.chapters where story_id = '${storyId}'`)).toBe(
      'She wrote 7 \\* 8 \\* 9 on the *wall* again.',
    );
    // The list beside the text takes the saved title without a reload.
    await expect(page.getByRole('navigation').getByRole('link', { name: /Sums/ })).toBeVisible();

    await page.getByRole('button', { name: 'Preview' }).click();
    const preview = page.getByRole('dialog');
    const text = preview.getByText('She wrote 7 * 8 * 9');
    await expect(text).toHaveCSS('font-family', /Literata/);
    const title = preview.getByRole('heading', { name: 'Sums' });
    expect((await text.boundingBox())?.x).toBe((await title.boundingBox())?.x);
    await preview.getByRole('button', { name: 'Close' }).click();
  });

  test('Schedule opens on Later, also after Publish opened on Now', async ({ browser }) => {
    const code = runSql(`select code from public.chapters where story_id = '${storyId}'`);
    const page = await openAsWriter(browser, `/write/s/${slug}/c/${code}`);
    await page.getByRole('button', { name: 'Publish chapter' }).first().click();
    const dialog = page.getByRole('dialog');
    await expect(dialog.getByRole('radio', { name: 'Now' })).toBeChecked();
    await page.keyboard.press('Escape');
    await page.getByRole('button', { name: 'Schedule' }).click();
    await expect(dialog.getByRole('radio', { name: 'Later' })).toBeChecked();
  });
});
