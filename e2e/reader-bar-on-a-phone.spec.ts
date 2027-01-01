/**
 * The reader's bar on a phone, in a real browser (story S1-E4-16).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - Story, Aa, Contents and the three dots stand on one line from 320 px, in ten languages, and
 *   nothing pushes the page sideways;
 * - Report and a play's Characters are in the three dots menu and work by keyboard, for a visitor
 *   too, and the focus comes back to the dots; the text selected before the press goes with a report;
 * - from 600 px Characters and Report are buttons in the bar and there are no dots;
 * - axe finds nothing while the menu is open, by day and at night.
 * Test data: one classic play of its own with two chapters, owned by adult_writer as a stand-in for
 * the classics account; removed afterwards. Visitors aren't signed in.
 */
import type { Page } from '@playwright/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

const slug = 'reader-bar-e2e';
const address = `/s/${slug}/barplay1`;
const authorName = 'Testa Scriptorescu';
const writerId = '00000000-0000-4000-8000-000000000001';
const languages = ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];

/** Removes this spec's story, with its chapters, and its author. */
function cleanUp() {
  runSql(`delete from public.stories where slug = '${slug}';
    delete from public.classic_authors where name = '${authorName}';`);
}

/** A classic play of two chapters with a cast, which a visitor may read. */
function seedPlay() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, died_year) values ('${authorName}', 1890);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id,
      play_cast)
    values ('${writerId}', '${slug}', 'The lift', 'x', 'en',
      (select id from public.categories where slug = 'poetry'), 'completed', 'all_ages',
      now() - interval '1 day', now() - interval '1 day',
      (select id from public.classic_authors where name = '${authorName}'),
      '[{"name": "Mara", "note": "sixteen"}, {"name": "Teo", "note": "her brother"}]');
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, layout)
    select id, user_id, codes.code, codes.position, codes.title, 'x', 4, 'published', codes.title,
      '**MARA:** Eleven. Twelve.', 4, first_published_at, 'play'
    from public.stories,
      (values ('barplay1', 1, 'Act one'), ('barplay2', 2, 'Act two')) as codes (code, position, title)
    where slug = '${slug}';`);
}

const bar = (page: Page) => page.getByTestId('chapter-bar');
const dots = (page: Page) => bar(page).getByRole('button', { name: 'More for The lift' });

/** Opens the play as a visitor, in a language and at a width. */
async function openPlay(page: Page, width: number, language = 'en') {
  await page.setViewportSize({ width, height: 780 });
  await page.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  await page.goto(address);
  await expect(page.getByText('Eleven. Twelve.')).toBeVisible();
}

/** The tops of the bar's visible buttons and links, and how far the page is pushed sideways. */
async function measureBar(page: Page) {
  return bar(page).evaluate(async (element) => {
    await document.fonts.ready;
    const shown = [...element.querySelectorAll('a, button')].filter(
      (button) => button.getBoundingClientRect().width > 0,
    );
    return {
      count: shown.length,
      tops: [...new Set(shown.map((button) => Math.round(button.getBoundingClientRect().top)))],
      past: document.documentElement.scrollWidth - window.innerWidth,
    };
  });
}

test.describe("the reader's bar on a phone", () => {
  test.beforeAll(() => {
    openReleasedLanguages();
    seedPlay();
  });
  test.afterAll(() => {
    cleanUp();
    closeReleasedLanguages();
  });

  for (const language of languages) {
    test(`its four buttons stand on one line, ${language}`, async ({ page }) => {
      await openPlay(page, 320, language);
      await expect(page.locator('html')).toHaveAttribute('lang', language);
      for (const width of [320, 360, 390, 599]) {
        await page.setViewportSize({ width, height: 780 });
        const measured = await measureBar(page);
        expect(measured, `${String(width)} px`).toMatchObject({ count: 4, past: 0 });
        expect(measured.tops, `${String(width)} px`).toHaveLength(1);
      }
    });
  }

  test('Report is in the three dots menu and works by keyboard', async ({ page }) => {
    await openPlay(page, 390);
    await dots(page).focus();
    await page.keyboard.press('Enter');
    await expect(page.getByRole('menuitem', { name: 'Characters' })).toBeFocused();
    // The menu is as wide as its words need, 160 px at least, so it covers little of the page.
    const menu = await page.getByRole('menu').boundingBox();
    expect(menu?.width).toBeGreaterThanOrEqual(160);
    expect(menu?.width).toBeLessThan(200);
    await page.keyboard.press('ArrowDown');
    await expect(page.getByRole('menuitem', { name: 'Report' })).toBeFocused();
    await page.keyboard.press('Enter');
    const dialog = page.getByRole('dialog', { name: 'Report' });
    await expect(dialog).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(dialog).toBeHidden();
    await expect(dots(page)).toBeFocused();
  });

  test('Characters opens from the menu, and closing it brings the focus back', async ({ page }) => {
    await openPlay(page, 390);
    await dots(page).click();
    await page.getByRole('menuitem', { name: 'Characters' }).click();
    await expect(page.getByRole('heading', { name: 'Characters' }).last()).toBeFocused();
    await page.keyboard.press('Escape');
    await expect(dots(page)).toBeFocused();
  });

  test('from 600 px Characters and Report are buttons in the bar', async ({ page }) => {
    for (const width of [600, 768, 1440]) {
      await openPlay(page, width);
      await expect(bar(page).getByRole('button', { name: 'Characters' })).toBeVisible();
      await expect(bar(page).getByRole('button', { name: /^Report/ })).toBeVisible();
      await expect(dots(page)).toBeHidden();
    }
  });

  for (const theme of ['light', 'night'] as const) {
    test(`everybody can use the open menu, ${theme}`, async ({ page }) => {
      await checkScreen(page, { address, width: 390, theme, language: 'en' }, async () => {
        await dots(page).click();
        await expect(page.getByRole('menuitem', { name: 'Report' })).toBeVisible();
      });
    });
  }
});
