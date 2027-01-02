/**
 * The film script layout in a real browser (S1-E3-25; board D36-FilmScript).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * 1. Enter goes from a scene to its action, a button makes a character, and Enter goes on to the
 *    dialogue; the text is saved as ordinary Markdown;
 * 2. a reader sees the script's lines, the line over the title says "a film script", and nothing
 *    scrolls sideways on a phone;
 * 3. the editor and the reading page pass axe at 390, 768 and 1440 px, by day and at night, in
 *    Romanian and English.
 * Test data: one chapter made in SQL on adult_writer's seed story "The girl who fixed radios",
 * removed after; the story gets its genre and dates back.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000002';
const slug = 'the-girl-who-fixed-radios-seed02';
const code = 'filmtest';
const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000007';
const editorAddress = `/write/s/${slug}/c/${code}`;
const readerAddress = `/s/${slug}/${code}`;

/** The script as the editor stores it (src/lib/chapter-script-blocks.ts). */
const scriptText = [
  '### INT. LIGHTHOUSE - NIGHT',
  'Rain on the glass. INES counts the steps.',
  '**Ines**',
  '> (quietly)\n>\n> Did you hear that?',
  '## CUT TO:',
  '### EXT. HARBOR - DAWN',
].join('\n\n');

/** Removes the chapter and puts the story and the languages back. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${code}';`);
  runSql(`update public.stories set genre_slugs = '{}', first_published_at = null,
      last_chapter_published_at = null where id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id in ('${writerId}', '${readerId}');`);
}

/** The script as it starts: a published chapter of a Screenplays story. */
function seedScript() {
  cleanUp();
  runSql(`update public.stories set genre_slugs = array['screenplays'], first_published_at = now(),
      last_chapter_published_at = now() where id = '${storyId}';`);
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count,
      first_published_at, layout)
    values ('${storyId}', '${writerId}', '${code}', 1, 'The light', '${scriptText}', 20,
      'published', 'The light', '${scriptText}', 20, now(), 'script');`);
}

/** Opens an address in English as a persona, at a width. */
async function openAs(
  browser: Browser,
  persona: 'adult_writer' | 'teacher',
  address: string,
  width = 1440,
): Promise<Page> {
  const userId = persona === 'teacher' ? readerId : writerId;
  runSql(`update public.profiles set locale = 'en' where id = '${userId}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('the film script layout (S1-E3-25)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedScript);
  test.afterAll(cleanUp);

  test('the writer goes from a scene to its action, a character and the dialogue', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', editorAddress);
    await expect(page.getByRole('toolbar', { name: 'Formatting, script layout' })).toBeVisible();
    await page.waitForLoadState('networkidle');
    // The bar stays on one line, and a transition ends where the other lines end.
    const bar = await page
      .getByRole('toolbar', { name: 'Formatting, script layout' })
      .boundingBox();
    expect(bar?.height ?? 0).toBeLessThan(80);
    const endOf = async (kind: string) => {
      const box = await page.locator(`.ProseMirror > .tmc-script-${kind}`).first().boundingBox();
      return Math.round((box?.x ?? 0) + (box?.width ?? 0));
    };
    expect(await endOf('transition')).toBe(await endOf('scene'));
    await page.getByRole('textbox', { name: 'Chapter text' }).getByText('EXT. HARBOR').click();
    await page.keyboard.press('End');
    await page.keyboard.press('Enter');
    await page.keyboard.type('A boat comes in.');
    await page.keyboard.press('Enter');
    await page.getByRole('button', { name: 'Character', exact: true }).click();
    await page.keyboard.type('Oskar');
    await page.keyboard.press('Enter');
    await page.keyboard.type('It is only the sea.');
    const stored = () => runSql(`select draft_body from public.chapters where code = '${code}'`);
    await expect.poll(stored).toContain('A boat comes in.\n\n**Oskar**\n\n> It is only the sea.');
  });

  test('a reader sees the lines of the script, also on a phone', async ({ browser }) => {
    for (const width of [1440, 390]) {
      const page = await openAs(browser, 'teacher', readerAddress, width);
      await expect(page.getByText(/^Chapter \d+( of \d+)? · a film script$/)).toBeVisible();
      await expect(page.locator('.tmc-script-scene').first()).toHaveText('INT. LIGHTHOUSE - NIGHT');
      await expect(page.locator('.tmc-script-character')).toHaveText('Ines');
      await expect(page.locator('.tmc-script-dialogue')).toHaveText('Did you hear that?');
      // A speech has no quote box behind it, and it follows its speaker with no gap (board D36).
      const speech = page.locator('.tmc-script-speech').first();
      await expect(speech).toHaveCSS('background-color', 'rgba(0, 0, 0, 0)');
      await expect(speech).toHaveCSS('margin-top', '0px');
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
        width,
      );
      await page.context().close();
    }
  });

  for (const [what, persona, address] of [
    ['the editor', 'adult_writer', editorAddress],
    ['the reading page', 'teacher', readerAddress],
  ] as const) {
    test(`${what} passes axe at every width, by day and at night`, async ({ browser }) => {
      test.setTimeout(240_000);
      const userId = persona === 'teacher' ? readerId : writerId;
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona(persona)).session);
      for (const view of everyView([address])) {
        runSql(`update public.profiles set locale = '${view.language}' where id = '${userId}';`);
        const page = await context.newPage();
        await test.step(`axe at ${view.width} px, ${view.theme}, ${view.language}`, async () => {
          await checkScreen(page, view);
          await expect(page.locator('.tmc-script').first()).toBeVisible();
        });
        await page.close();
      }
    });
  }
});
