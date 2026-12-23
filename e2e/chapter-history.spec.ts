/**
 * The chapter editor's History in a real browser (NEWLOOK-7b, board D20).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a writer's save keeps the words it replaced as an autosave version;
 * - History lists "Now" and that version, compares them word by word (the new words underlined,
 *   "Added 3 words" in the paper's foot) and the bar reads "comparing with Today, …";
 * - "Show this version only" shows the earlier words alone;
 * - "Restore this version" puts the earlier words back in the draft, keeps the words of now as a
 *   version, goes back to writing and says the version is back; readers' text doesn't change;
 * - a recipe's History brings its boxes back with the words, and a version without boxes says so
 *   instead of offering Restore (S1-E3-18);
 * - History passes axe by day and at night, in Romanian and English, at 1440 and 390 px.
 * Test data: a story of adult_writer's made here ("history-seed01"), deleted after.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, LANGUAGE_STORAGE_KEY, type ScreenView } from './support/accessibility';
import { editorSaveStatus } from './support/chapterEditor';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';
const slug = 'history-seed01';
const code = 'e2ehist1';
const editorAddress = `/write/s/${slug}/c/${code}`;

/** Removes this spec's story (its chapters and their versions go with it). */
function cleanUp() {
  runSql(`
    delete from public.chapters where story_id in (select id from public.stories where slug = '${slug}');
    delete from public.stories where slug = '${slug}';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** The writer's story with one draft chapter. */
function seedStory() {
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating)
    values ('${writerId}', '${slug}', 'Liftul', 'Un lift oprit.', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages');
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count)
    select id, user_id, '${code}', 1, 'Between floors', 'The lift stopped with a small sigh.', 7
    from public.stories where slug = '${slug}';`);
}

/** Opens the editor in English as adult_writer, in a fresh browser context. */
async function openEditor(browser: Browser): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(editorAddress);
  return page;
}

/** Opens History from the formatting bar. */
async function openHistory(page: Page) {
  await page
    .getByRole('button', { name: /^(History|Istoric)$/ })
    .filter({ visible: true })
    .click();
  await expect(page.getByRole('navigation', { name: /^(Versions|Versiuni)$/ })).toBeVisible();
}

test.describe('chapter History (NEWLOOK-7b, board D20)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory();
  });
  test.afterAll(cleanUp);

  test('a save keeps the old words; History compares them with Now and restores them', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    // Step 1: add three words and leave the text, which saves at once.
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await text.click();
    await page.keyboard.press('ControlOrMeta+End');
    await page.keyboard.type(' Then it moved.');
    await page.getByRole('textbox', { name: 'Chapter title' }).focus();
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    expect(
      runSql(`select count(*) from public.chapter_revisions
        where reason = 'autosave' and body = 'The lift stopped with a small sigh.'`),
    ).toBe('1');

    // Step 2: History lists Now and the autosave, and compares the autosave with Now.
    await openHistory(page);
    const versions = page.getByRole('navigation', { name: 'Versions' });
    await expect(versions.getByRole('button', { name: /^Now/ })).toBeVisible();
    const autosave = versions.getByRole('button', { name: /^Today, \d\d:\d\d\s*Autosave$/ });
    await expect(autosave).toHaveAttribute('aria-current', 'true');
    await expect(page.getByRole('navigation', { name: 'Chapter editor' })).toContainText(
      /Chapter 1 · comparing with Today, \d\d:\d\d/,
    );
    const paper = page.getByRole('region', { name: 'Chapter text compared' });
    await expect(paper.locator('ins.tmc-history-added').first()).toHaveText('Then it moved.');
    await expect(paper).toContainText('Added 3 words · Removed 0 words');

    // Step 3: the version alone, without marks.
    await page.getByRole('switch', { name: 'Show this version only' }).click();
    await expect(paper.locator('ins')).toHaveCount(0);
    await expect(paper).toContainText('The lift stopped with a small sigh.');

    // Step 4: restore; the draft takes the old words, the words of now stay as a version.
    await page.getByRole('button', { name: 'Restore this version' }).click();
    await expect(
      page.getByText(/is back in the draft\. Readers see it after Publish\./),
    ).toBeVisible();
    await expect(text).toHaveText('The lift stopped with a small sigh.');
    expect(runSql(`select draft_body from public.chapters where code = '${code}'`)).toBe(
      'The lift stopped with a small sigh.',
    );
    expect(
      runSql(`select count(*) from public.chapter_revisions
        where reason = 'autosave' and body like '%sigh. Then it moved.'`),
    ).toBe('1');
    // Readers' text is untouched: the chapter was never published.
    expect(
      runSql(
        `select coalesce(published_body, '(none)') from public.chapters where code = '${code}'`,
      ),
    ).toBe('(none)');
  });

  test('a recipe gets its boxes back; a version without boxes can’t be restored', async ({
    browser,
  }) => {
    // Step 1: the chapter becomes a recipe with potatoes; one version holds lentils with their
    // boxes, and an older one only words, as versions kept before S1-E3-18 do.
    runSql(`
      delete from public.chapter_revisions
        where chapter_id in (select id from public.chapters where code = '${code}');
      update public.chapters set layout = 'recipe', draft_title = 'Soup',
        draft_body = 'Potatoes', draft_layout_fields = '{"ingredients": [{"item": "Potatoes"}]}'
        where code = '${code}';
      delete from public.chapter_revisions
        where chapter_id in (select id from public.chapters where code = '${code}');
      insert into public.chapter_revisions
        (chapter_id, user_id, created_by_user_id, reason, title, body, layout_fields, created_at)
      select id, user_id, user_id, 'autosave', 'Soup', kept.body, kept.boxes,
        now() - kept.age
      from public.chapters, (values
        ('Lentils', '{"ingredients": [{"item": "Lentils"}]}'::jsonb, interval '1 day'),
        ('Only words', null, interval '2 days')) as kept(body, boxes, age)
      where code = '${code}';`);
    const page = await openEditor(browser);
    await openHistory(page);
    const versions = page.getByRole('navigation', { name: 'Versions' }).getByRole('button');
    // Now stands alone until the list arrives, so wait for it and both versions; before that the
    // last row is Now itself.
    await expect(versions).toHaveCount(3);

    // Step 2: the oldest version has no boxes, so the page says so and offers no Restore.
    await versions.last().click();
    await expect(page.getByText(/This version has no boxes for this layout/)).toBeVisible();
    await expect(page.getByRole('button', { name: 'Restore this version' })).toHaveCount(0);

    // Step 3: the lentils come back, boxes included.
    await versions.nth(1).click();
    await page.getByRole('button', { name: 'Restore this version' }).click();
    await expect(page.getByText(/is back in the draft/)).toBeVisible();
    expect(
      runSql(`select draft_layout_fields #>> '{ingredients,0,item}' from public.chapters
        where code = '${code}'`),
    ).toBe('Lentils');
  });

  test.describe('History is accessible', () => {
    const views: ScreenView[] = [];
    for (const theme of ['light', 'night'] as const) {
      for (const language of ['ro', 'en'] as const) {
        views.push({ address: editorAddress, width: 1440, theme, language });
      }
      views.push({ address: editorAddress, width: 390, theme, language: 'en' });
    }
    for (const view of views) {
      test(`axe: History at ${view.width} px, ${view.theme}, ${view.language}`, async ({
        page,
      }) => {
        // The account's own language wins over the device's (S1-E1-04).
        runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
        await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
        await checkScreen(page, view, openHistory);
      });
    }
  });
});
