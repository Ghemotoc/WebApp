/**
 * What the quality check of 25 Dec 2026 found in Story Atlas, in a real browser (story S1-E17-36).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - At a glance names the writer by pen name, calls the category "Category", leaves out a
 *   publishing route nobody picked, and takes a linked project typed without "https://";
 * - "New character" puts the cursor in the new name, and the side menu's number follows;
 * - a text with an HTML tag says what to change instead of promising another try;
 * - the tinted page reaches the footer, and "Write" is marked in the top bar;
 * - readers see names, not [[brackets]], and "/s/<story>/atlas" opens the first shared part;
 * - on a phone the section line shows the section open now.
 * Test data: adult_writer gets one published story of its own, deleted at the end.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storyId = 'e2e17360-0000-4000-9000-000000000001';
const slug = 'atlas-quality-seed01';
const maraId = 'e2e17360-0000-4000-8000-000000000001';
const planAddress = `/plan/s/${slug}`;

/** Removes this spec's story and puts the writer's names and language back. */
function cleanUp() {
  runSql(`
    delete from public.chapters where story_id = '${storyId}';
    delete from public.stories where id = '${storyId}';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** A published story with Mara, whose sheet links to Ilie, shown to readers. */
function seedStory() {
  runSql(`
    insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${storyId}', '${writerId}', '${slug}', 'Portul', 'Un port.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
                                 published_title, published_body, first_published_at, last_published_at)
    values ('${storyId}', '${writerId}', 'e2e36aaa', 1, 'Sosirea', 'Unu.', 'published', 'Sosirea', 'Unu.', now(), now());
    insert into public.story_characters (id, story_id, user_id, name, sheet)
    values ('${maraId}', '${storyId}', '${writerId}', 'Mara', '{"occupation": "Works for [[Ilie]]"}');`);
}

/** Opens an address in English, as the writer or as a visitor, at a width. */
async function openPage(
  browser: Browser,
  path: string,
  { isWriter = true, width = 1440 } = {},
): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  if (isWriter) await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('Story Atlas, quality check (S1-E17-36)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory();
  });
  test.afterAll(cleanUp);

  test('At a glance reads as the writer knows it', async ({ browser }) => {
    const page = await openPage(browser, planAddress);
    const penName = runSql(
      `select coalesce(nullif(pen_name, ''), handle) from public.profiles where id = '${writerId}'`,
    );
    const hero = page.getByRole('region', { name: 'The story' });
    await expect(hero.getByText(penName, { exact: true })).toBeVisible();
    await expect(hero.getByText('Not decided yet')).toHaveCount(0);
    await expect(page.getByLabel('Category')).toBeVisible();
    // An address without its start is taken, and saved whole.
    await page.locator('#atlas-linked-address').fill('example.com/board');
    await page.keyboard.press('Tab');
    await expect
      .poll(() =>
        runSql(`select linked_project_url from public.story_plans where story_id = '${storyId}'`),
      )
      .toBe('https://example.com/board');
  });

  test('the frame says where the writer is and reaches the footer', async ({ browser }) => {
    const page = await openPage(browser, `${planAddress}/ideas`);
    const write = page
      .getByRole('navigation', { name: 'Main' })
      .getByRole('link', { name: 'Write' });
    await expect(write).toHaveCSS('text-decoration-line', 'underline');
    // No white strip between the tinted page and the footer, once the page has loaded.
    await expect(page.locator('.bg-editor-page').first()).toBeVisible();
    const gap = await page.evaluate(() => {
      const tinted = document.querySelector('.bg-editor-page')?.getBoundingClientRect().bottom ?? 0;
      return (document.querySelector('footer')?.getBoundingClientRect().top ?? 0) - tinted;
    });
    expect(Math.round(gap)).toBeLessThanOrEqual(0);
  });

  test('a new character is ready to name, and the menu counts it', async ({ browser }) => {
    const page = await openPage(browser, `${planAddress}/characters`);
    const menuLink = page
      .getByRole('main')
      .getByRole('link', { name: /^Characters/ })
      .first();
    await expect(menuLink).toContainText('1');
    await page.getByRole('button', { name: 'New character' }).click();
    const name = page.getByRole('textbox', { name: 'Name', exact: true });
    await expect(name).toBeFocused();
    await expect(menuLink).toContainText('2');
    await page.keyboard.type('Ilie');
    await expect(page.locator('#atlas-character-name-save')).toHaveText('Saved');
  });

  test('a text with an HTML tag says what to take out', async ({ browser }) => {
    const entryId = 'e2e17360-0000-4000-8000-0000000000e1';
    runSql(`insert into public.story_bible_entries (id, story_id, user_id, section_id, title, body)
      select '${entryId}', story_id, user_id, id, 'Farul', '' from public.story_bible_sections
      where story_id = '${storyId}' order by position limit 1;`);
    const page = await openPage(browser, `${planAddress}/world/${entryId}?edit`);
    await page.locator('#atlas-bible-entry-body').fill('A <b>dark</b> tower.');
    await expect(page.getByText(/Take out HTML tags/)).toBeVisible();
  });

  test('readers see names without brackets, from the plan’s short address', async ({ browser }) => {
    runSql(`
      insert into public.story_plans (story_id, user_id) values ('${storyId}', '${writerId}')
        on conflict do nothing;
      update public.story_plans set public_areas = '{characters}' where story_id = '${storyId}';`);
    const page = await openPage(browser, `/s/${slug}/atlas`, { isWriter: false });
    await expect(page).toHaveURL(new RegExp(`/s/${slug}/atlas/characters$`));
    // On the card in the list, then on the character's own page.
    await expect(page.getByText('Works for Ilie').first()).toBeVisible();
    await page.goto(`/s/${slug}/atlas/characters/${maraId}`);
    await expect(page.getByText('Works for Ilie').first()).toBeVisible();
    await expect(page.getByRole('main')).not.toContainText('[[');
  });

  test('on a phone the section line shows the section open now', async ({ browser }) => {
    const page = await openPage(browser, `${planAddress}/marketing`, { width: 390 });
    // The side menu is in the page too, hidden on a phone.
    const current = page
      .locator('nav [aria-current="page"]:visible')
      .filter({ hasText: 'Marketing' })
      .first();
    await expect(current).toBeInViewport({ ratio: 1 });
  });
});
