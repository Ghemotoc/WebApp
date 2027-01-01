/**
 * The play reader in a real browser (bundle LAYOUTS-3; board B16-ReaderPlay).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * 1. from 600 px a speech's name sits in its own column at the left of its line, and the first
 *    direction after a scene heading is centred while the others line up with the lines;
 * 2. on a 390 px phone the name sits above its line and nothing scrolls sideways;
 * 3. the Characters box lists the story's cast at the start of the chapter, and the people button
 *    in the chapter bar opens the same list and gives focus back when it closes;
 * 4. the reader passes axe at 390, 768 and 1440 px, light and night, ro and en, and the play's
 *    parts keep to the look rules by day and at night.
 * Test data: one published chapter made in SQL on adult_writer's seed story "The girl who fixed
 * radios" and a two-name cast on that story; both are removed after.
 */
import { type Browser, type Locator, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { findLookIssues } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000002';
const slug = 'the-girl-who-fixed-radios-seed02';
const code = 'playread';
/** The teacher persona's user ID (supabase/seed.sql), an adult reader. Used only in SQL. */
const readerId = '00000000-0000-4000-8000-000000000007';
const writerId = '00000000-0000-4000-8000-000000000001';

/** The play's text as the editor stores it (LAYOUTS-2). */
const playText = [
  '## Act one',
  '### Scene 2',
  '*The lift cage, going down. Thursday evening.*',
  '*The cage shudders. A bulb swings over their heads.*',
  '**MARA:** Eleven. Twelve.',
  '**TEO:** You know you don’t have to count. It always gets there.',
].join('\n\n');

/** Removes this spec's chapter and cast and puts the reader's language back. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${code}';`);
  runSql(`update public.stories set play_cast = '[]', first_published_at = null,
      last_chapter_published_at = null where id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${readerId}';`);
}

/** A published play chapter, and the story's cast. */
function seedPlay() {
  cleanUp();
  const body = playText.replaceAll("'", "''");
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, layout)
    values ('${storyId}', '${writerId}', '${code}', 1, 'Epilogue: Spring', '${body}', 30,
      'published', 'Epilogue: Spring', '${body}', 30, now(), 'play');`);
  runSql(`update public.stories set first_published_at = coalesce(first_published_at, now()),
      last_chapter_published_at = now(),
      play_cast = '[{"name": "Mara", "note": "sings alto, sixteen"}, {"name": "Teo", "note": "her brother"}]'
    where id = '${storyId}';`);
}

/** Where an element sits on screen. */
interface Box {
  x: number;
  y: number;
  height: number;
}

/**
 * Where the first speech's name and line sit, measured together once the page's fonts have
 * loaded, so a late web font can't move one between two separate reads (that made the checks
 * flaky on CI).
 *
 * @param page - the open chapter
 * @returns the boxes of the first speech's name and line
 */
async function speechBoxes(page: Page): Promise<{ name: Box; line: Box }> {
  return page.evaluate(async () => {
    // Step 1: wait for the web fonts, which change the size of the text.
    await document.fonts.ready;
    // Step 2: read both boxes in the same frame.
    const speech = document.querySelector('.tmc-play-say');
    const name = speech?.querySelector('.tmc-play-who')?.getBoundingClientRect();
    const line = speech?.querySelector('.tmc-play-line')?.getBoundingClientRect();
    if (name === undefined || line === undefined) throw new Error('The speech is not on screen.');
    return {
      name: { x: name.x, y: name.y, height: name.height },
      line: { x: line.x, y: line.y, height: line.height },
    };
  });
}

/**
 * Where an element sits on screen, after the fonts have loaded.
 *
 * @param locator - the element
 * @returns its box; fails the test when it isn't drawn
 */
async function boxOf(locator: Locator): Promise<Box> {
  await locator.page().evaluate(async () => {
    await document.fonts.ready;
  });
  const box = await locator.boundingBox();
  if (box === null) throw new Error('The element is not on screen.');
  return box;
}

/** Opens the chapter in English as the teacher persona, at a width. */
async function openPlay(browser: Browser, width: number): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${readerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(`/s/${slug}/${code}`);
  await expect(page.locator('.tmc-play-say').first()).toBeVisible();
  return page;
}

test.describe('play reader (LAYOUTS-3)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedPlay);
  test.afterAll(cleanUp);

  test('from 600 px each name sits in a column beside its line', async ({ browser }) => {
    const page = await openPlay(browser, 1440);
    await expect(page.getByText(/^Chapter \d+( of \d+)? · a play$/)).toBeVisible();
    const speech = page.locator('.tmc-play-say').first();
    const { name, line } = await speechBoxes(page);
    // The name is at the left and the line starts to its right, on the same row: the two sit on
    // one baseline, so their tops differ by less than one line of text (the name is smaller).
    expect(line.x).toBeGreaterThan(name.x + 100);
    expect(Math.abs(line.y - name.y)).toBeLessThan(24);
    // A screen reader still hears "MARA:" before the line.
    await expect(speech.locator('.tmc-play-who')).toHaveText('MARA:');
    // The scene's setting is centred; the next direction lines up with the lines.
    const setting = page.locator('.tmc-play-setting');
    await expect(setting).toHaveCSS('text-align', 'center');
    const direction = page.locator('.tmc-play-direction:not(.tmc-play-setting)');
    const directionBox = await boxOf(direction);
    expect(Math.abs(directionBox.x - line.x)).toBeLessThan(2);
    await expectNoDoodles(page);
  });

  test('on a 390 px phone each name sits above its line', async ({ browser }) => {
    const page = await openPlay(browser, 390);
    const { name, line } = await speechBoxes(page);
    expect(line.y).toBeGreaterThan(name.y + name.height - 1);
    expect(Math.abs(line.x - name.x)).toBeLessThan(2);
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      390,
    );
  });

  test('the Characters box and the people button list the cast', async ({ browser }) => {
    const page = await openPlay(browser, 1440);
    // The box at the start of the chapter, under the byline.
    const box = page.getByRole('region', { name: 'Characters' });
    await expect(box.locator('dt')).toHaveText(['Mara', 'Teo']);
    await expect(box.locator('dd')).toHaveText(['sings alto, sixteen', 'her brother']);
    // The button in the chapter bar opens the same list and closes it with Escape.
    const button = page
      .getByRole('navigation', { name: 'Chapter' })
      .getByRole('button', { name: 'Characters' });
    await button.click();
    await expect(button).toHaveAttribute('aria-expanded', 'true');
    const panel = page.locator('#chapter-characters-panel');
    await expect(panel.locator('dt')).toHaveText(['Mara', 'Teo']);
    await page.keyboard.press('Escape');
    await expect(button).toHaveAttribute('aria-expanded', 'false');
    await expect(button).toBeFocused();
  });

  test('the play reader passes axe at every width, light and night, ro and en', async ({
    browser,
  }) => {
    test.setTimeout(240_000);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    for (const view of everyView([`/s/${slug}/${code}`])) {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${readerId}';`);
      const page = await context.newPage();
      await test.step(`axe at ${view.width} px, ${view.theme}, ${view.language}`, async () => {
        await checkScreen(page, view);
        await expect(page.locator('.tmc-play')).toBeVisible();
      });
      await page.close();
    }
  });

  test('the play parts keep to the look rules by day and at night', async ({ browser }) => {
    test.setTimeout(120_000);
    runSql(`update public.profiles set locale = 'en' where id = '${readerId}';`);
    for (const theme of ['day', 'night'] as const) {
      const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
      await useSessionInBrowser(context, (await signInPersona('teacher')).session);
      await context.addInitScript(
        ([languageKey, themeKey, chosenTheme]) => {
          localStorage.setItem(languageKey, 'en');
          localStorage.setItem(themeKey, chosenTheme);
        },
        [LANGUAGE_STORAGE_KEY, THEME_STORAGE_KEY, theme] as const,
      );
      const page = await context.newPage();
      await page.goto(`/s/${slug}/${code}`);
      await expect(page.locator('.tmc-play-say').first()).toBeVisible();
      await page.waitForLoadState('networkidle');
      // The chapter's column and the parts just inside it (named "div[chapter-page] > …") are
      // left out, as since before the wide reader (WIDE); since V82 (Robert, 12 Dec 2026) the
      // column itself has no corners or padding, as the paper fills the reading area. The
      // Characters box, the bar's button and everything else on the page are measured.
      const issues = (await findLookIssues(page)).filter(
        (issue) => !issue.element.includes('div[chapter-page] '),
      );
      const report = issues.map((issue) => `${issue.property} ${issue.value} on ${issue.element}`);
      expect(report, `values outside the look rules, ${theme}`).toEqual([]);
      await context.close();
    }
  });
});
