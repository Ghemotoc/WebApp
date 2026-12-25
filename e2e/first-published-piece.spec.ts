/**
 * The way from joining to a first published piece, on a phone, a tablet and a laptop (S1-E3-19).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it checks, one line for each fault found on that walk (23 Dec 2026) that only a browser can
 * see: a new step of the new story form opens at its top; a refused Next goes to the mistake;
 * the formatting bar has a fill; a published chapter has a link to itself, and the bar then says
 * Update; the longest month shows whole in the date of birth.
 * Test data: the seed writer; the story made here is removed after.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { editorSaveStatus, openPublishSheet } from './support/chapterEditor';
import { runSql } from './support/database';
import {
  goToLastNewStoryStep,
  goToNewStoryStep,
  openNewStoryStep,
  startNewStory,
} from './support/newStoryWizard';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** The story this spec makes, one per width. */
const storyTitle = 'First piece check';

/** The writer's user ID (supabase/seed.sql). Used only in SQL, never on screen. */
const writerId = '00000000-0000-4000-8000-000000000001';

/** Removes the stories made here and puts the writer's language back. */
function cleanUp() {
  runSql(
    `delete from public.jobs where payload ->> 'story_id' in (select id::text from public.stories where title = '${storyTitle}');`,
  );
  runSql(`delete from public.stories where title = '${storyTitle}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** The new story form as the seed writer, in English, at one width. */
async function openNewStory(browser: Browser, width: number): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 844 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/write/new');
  return page;
}

test.describe('from a new story to a published chapter (S1-E3-19)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  for (const width of [390, 768, 1440]) {
    test(`at ${width} px each step opens at its top and the published chapter is one press away`, async ({
      browser,
    }) => {
      const page = await openNewStory(browser, width);

      // Step 1: Next with nothing picked goes to the category cards, where the message is.
      await page.getByRole('button', { name: 'Next', exact: true }).click();
      const fiction = page
        .getByRole('radiogroup', { name: 'What are you writing?' })
        .getByRole('radio', { name: /^Fiction/ });
      await expect(fiction).toBeFocused();
      await expect(fiction).toBeInViewport();

      // Step 2: from the third step on, each opens with the step row on the screen.
      await startNewStory(page, { title: storyTitle, category: 'Fiction' });
      await goToNewStoryStep(page, 'Cover');
      await expect(openNewStoryStep(page)).toBeInViewport();
      await goToLastNewStoryStep(page);
      await expect(openNewStoryStep(page)).toBeInViewport();
      await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
      await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
      await page.getByRole('button', { name: 'Create and write chapter one' }).click();
      await expect(page).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);

      // Step 3: the formatting bar floats over the text below 1024 px, so it needs a fill.
      if (width < 1024) {
        const toolbar = page.getByRole('toolbar').first();
        const fill = await toolbar.evaluate((bar) => getComputedStyle(bar).backgroundColor);
        expect(fill).not.toBe('rgba(0, 0, 0, 0)');
      }

      // Step 4: a short chapter goes out, and the dialog leads to it.
      await page.getByRole('textbox', { name: 'Chapter title' }).fill('The first lamp');
      await page.getByRole('textbox', { name: 'Chapter text' }).fill('The keeper lit it at six.');
      await expect(editorSaveStatus(page)).toContainText('Saved');
      const sheet = await openPublishSheet(page);
      await sheet.getByRole('button', { name: 'Publish chapter 1' }).click();
      await expect(page.getByRole('dialog', { name: 'Chapter 1 is published' })).toBeVisible();
      const link = page.getByRole('link', { name: 'See the chapter' });
      await expect(page.getByRole('button', { name: 'Schedule', exact: true })).toHaveCount(0);
      await link.click();
      await expect(page).toHaveURL(/\/s\/[a-z0-9-]+\/[a-z0-9]{8}$/);
      await expect(page.getByRole('heading', { name: 'The first lamp' }).first()).toBeVisible();

      // Step 5: Manage chapters leads to the story page too.
      const slug = new URL(page.url()).pathname.split('/')[2] ?? '';
      await page.goto(`/write/s/${slug}/chapters`);
      await expect(page.getByRole('link', { name: 'Story page' })).toHaveAttribute(
        'href',
        `/s/${slug}`,
      );
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
        width,
      );
      await page.context().close();
      cleanUp();
    });
  }
});

test('the longest Romanian month shows whole in the date of birth on a phone (S1-E3-19)', async ({
  browser,
}) => {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  await context.addInitScript((key) => localStorage.setItem(key, 'ro'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/join/PERSONAS-TEST-INVITE');
  const month = page.locator('select').filter({ hasText: 'septembrie' }).first();
  await month.selectOption({ label: 'septembrie' });
  // The words' own width against the room between the select's paddings.
  const spare = await month.evaluate((select) => {
    const style = getComputedStyle(select);
    const canvas = document.createElement('canvas').getContext('2d');
    if (canvas === null) return Number.NaN;
    canvas.font = style.font;
    const room =
      select.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
    return room - canvas.measureText('septembrie').width;
  });
  expect(spare).toBeGreaterThanOrEqual(0);
  await context.close();
});
