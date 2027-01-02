/**
 * A word's meaning in the reader, in a real browser (story S1-E4-18a; board B30-ReaderWord).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves: one chosen word of an English story shows its meaning, source and today's
 * buttons; only the word is sent; two words keep today's bar; Escape closes the card; a word the
 * dictionary lacks says so; the card stays inside a phone and passes axe by day and at night.
 * Test data: one published English story of adult_writer, made and removed here.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const storySlug = 'word-meaning-seed01';
const address = `/s/${storySlug}/wordmn01`;

/** Removes this spec's story (its chapter goes with it). */
function cleanUp() {
  runSql(`delete from public.chapters where code = 'wordmn01';
    delete from public.stories where slug = '${storySlug}';`);
}

test.beforeAll(() => {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating,
      first_published_at, last_chapter_published_at)
    values ('${adultWriterId}', '${storySlug}', 'The Lamp Room', 'A light.', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'wordmn01', 1, 'One', 'x', 8, 'published', 'One',
      'The keeper wakes the zzzqx lighthouse every night.', 8, now()
    from public.stories where slug = '${storySlug}';`);
});

test.afterAll(cleanUp);

/** Opens the chapter as a signed-in reader. */
async function openChapter(
  browser: Browser,
  viewport: { width: number; height: number },
  theme: 'light' | 'night' = 'light',
  hasTouch = false,
): Promise<Page> {
  const context = await browser.newContext({ viewport, hasTouch });
  runSql(`update public.profiles set locale = 'en' where handle = 'teen_17';`);
  await useSessionInBrowser(context, (await signInPersona('teen_17')).session);
  await context.addInitScript(
    ([languageKey, themeKey, themeValue]) => {
      localStorage.setItem(languageKey, 'en');
      localStorage.setItem(themeKey, themeValue);
    },
    [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY, theme] as const,
  );
  const page = await context.newPage();
  await page.goto(address);
  await expect(page.locator('.tmc-chapter-text p').first()).toBeVisible();
  return page;
}

/** Selects words of the first paragraph as a mouse would, then lets the mouse go. */
async function select(page: Page, words: string) {
  await page.evaluate((chosen) => {
    const text = document.querySelector('.tmc-chapter-text p')?.firstChild;
    const from = text?.textContent?.indexOf(chosen) ?? -1;
    if (!text || from < 0) throw new Error('words not found');
    const range = document.createRange();
    range.setStart(text, from);
    range.setEnd(text, from + chosen.length);
    window.getSelection()?.removeAllRanges();
    window.getSelection()?.addRange(range);
    document.dispatchEvent(new MouseEvent('mouseup', { bubbles: true }));
  }, words);
}

test('one word shows its meaning, and only the word is sent', async ({ browser }) => {
  const page = await openChapter(browser, { width: 1440, height: 900 });
  const sent: string[] = [];
  page.on('request', (request) => {
    if (request.url().includes('/api/word-meaning')) {
      sent.push(`${new URL(request.url()).search}|${request.postData() ?? ''}`);
    }
  });
  await select(page, 'wakes');
  const card = page.getByRole('group', { name: 'Meaning of wake' });
  await expect(card).toBeVisible();
  await expect(card.getByRole('listitem').first()).toBeVisible();
  await expect(card.getByRole('link', { name: 'Open English WordNet' })).toBeVisible();
  await expect(card.getByRole('button', { name: 'Add a note' })).toBeVisible();
  await expect(card.getByRole('button', { name: 'Quote card' })).toBeVisible();
  expect(sent).toEqual(['|{"language":"en","word":"wakes"}']);

  // Escape closes the card and leaves the word chosen, with today's bar.
  await page.keyboard.press('Escape');
  await expect(card).toBeHidden();
  await expect(page.getByRole('group', { name: 'Comment on the chosen words' })).toBeVisible();
  expect(await page.evaluate(() => window.getSelection()?.toString())).toBe('wakes');

  // Two words keep the bar; a word the dictionary lacks says so, with no source.
  await select(page, 'every night');
  await expect(page.getByRole('group', { name: /Meaning of/ })).toBeHidden();
  await select(page, 'zzzqx');
  const unknown = page.getByRole('group', { name: 'Meaning of zzzqx' });
  await expect(unknown).toContainText('We don');
  await expect(unknown.getByRole('link')).toHaveCount(0);
});

for (const [width, theme] of [
  [390, 'light'],
  [768, 'light'],
  [1440, 'night'],
] as const) {
  test(`the card fits at ${String(width)} px (${theme}) and passes axe`, async ({ browser }) => {
    // The narrow one is a phone: a touch screen, where the card sits at the foot.
    const page = await openChapter(browser, { width, height: 844 }, theme, width === 390);
    await select(page, 'lighthouse');
    const card = page.getByRole('group', { name: 'Meaning of lighthouse' });
    await expect(card.getByRole('listitem').first()).toBeVisible();
    const box = await card.boundingBox();
    expect(box && box.x >= 0 && box.x + box.width <= width).toBe(true);
    expect(box && box.y >= 0 && box.y + box.height <= 844).toBe(true);
    if (width === 390) expect(box && Math.round(box.y + box.height)).toBe(844 - 16);
    const results = await new AxeBuilder({ page }).include('.tmc-word-card').analyze();
    expect(results.violations).toEqual([]);
    await page.screenshot({ path: `/tmp/speed/dict/card-${String(width)}.png` });
  });
}
