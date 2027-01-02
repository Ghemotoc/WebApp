/**
 * Song lyrics (S1-E3-27, board D34) and audio drama (S1-E3-26, board D35) in a real browser.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * 1. in a Song lyrics story the Verse, Chorus and Bridge buttons name a stanza, pasted lyrics get
 *    their names, and the text is saved with them;
 * 2. in an Audio drama the Sound button and "MUSIC:" make their lines, and Enter starts a name;
 * 3. the reader shows each part's name and each sound's box, also on a phone, and the line over
 *    the title says what the chapter is;
 * 4. both editors and both reading pages pass axe at 390, 768 and 1440 px, by day and at night,
 *    in Romanian and English, and keep to the look rules.
 * Test data: two chapters made in SQL on adult_writer's two seed stories; both are removed after,
 * and the stories get their genres and dates back.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { findLookIssues } from './support/lookCheck';
import { signInPersona, useSessionInBrowser } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000007';

/** The song: a chapter of "Stația meteo". */
const song = {
  storyId: '00000000-0000-4000-9000-000000000001',
  slug: 'statia-meteo-seed01',
  code: 'songtest',
  genre: 'song_lyrics',
  layout: 'poem',
  title: 'Keep the light on',
  text: [
    '**[Verse 1]**\\\nThe last tram leaves at ten past one,\\\nthe driver knows my name.',
    '**[Chorus]**\\\nSo keep the light on, keep the light on,\\\nI’m four stops from the door.',
    'No name over this one.',
  ].join('\n\n'),
};

/** The audio drama: a chapter of "The girl who fixed radios". */
const drama = {
  storyId: '00000000-0000-4000-9000-000000000002',
  slug: 'the-girl-who-fixed-radios-seed02',
  code: 'audiotes',
  genre: 'audio_drama',
  layout: 'play',
  title: 'Three knocks',
  text: [
    '### Scene 1',
    '*A lighthouse kitchen. Two in the morning.*',
    '**[Sound]** Wind. A chair scrapes on stone.',
    '**INES:** Did you hear that?',
    '**[Music]** One low cello note. It holds until the door opens.',
    '**OSKAR:** It’s the sea.',
  ].join('\n\n'),
};

type TestChapter = typeof song;

/** Removes the two chapters and puts the stories and the languages back. */
function cleanUp() {
  for (const { code, storyId } of [song, drama]) {
    runSql(`delete from public.chapters where code = '${code}';`);
    runSql(`update public.stories set genre_slugs = '{}', first_published_at = null,
        last_chapter_published_at = null where id = '${storyId}';`);
  }
  runSql(`update public.profiles set locale = 'ro' where id in ('${writerId}', '${readerId}');`);
}

/** The two chapters as they start: published, in stories with the two genres. */
function seedChapters() {
  cleanUp();
  for (const { storyId, code, title, text, layout, genre } of [song, drama]) {
    runSql(`update public.stories set genre_slugs = array['${genre}'], first_published_at = now(),
        last_chapter_published_at = now() where id = '${storyId}';`);
    runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, status, published_title, published_body, published_word_count,
        first_published_at, layout)
      values ('${storyId}', '${writerId}', '${code}', 1, '${title}', '${text}', 30,
        'published', '${title}', '${text}', 30, now(), '${layout}');`);
  }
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

/** The writing page of a chapter. */
const editorAddress = ({ slug, code }: TestChapter) => `/write/s/${slug}/c/${code}`;
/** The reading page of a chapter. */
const readerAddress = ({ slug, code }: TestChapter) => `/s/${slug}/${code}`;

/** Opens a chapter to write in, and waits for the late answers that can move the caret. */
async function openEditor(browser: Browser, chapter: TestChapter): Promise<Page> {
  const page = await openAs(browser, 'adult_writer', editorAddress(chapter));
  await expect(page.getByRole('textbox', { name: 'Chapter text' })).toBeVisible();
  await page.waitForLoadState('networkidle');
  return page;
}

/** The chapter's words as they are stored, without the marks Markdown puts before brackets. */
function storedText(code: string): string {
  return runSql(`select draft_body from public.chapters where code = '${code}'`).replace(
    /\\([[\]])/g,
    '$1',
  );
}

test.describe('songs and audio drama (S1-E3-27, S1-E3-26)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedChapters);
  test.afterAll(cleanUp);

  test('the writer names a stanza with a button, and pasted lyrics get their names', async ({
    browser,
  }) => {
    const page = await openEditor(browser, song);
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await expect(text.locator('.tmc-song-part')).toHaveText(['Verse 1', 'Chorus']);
    // The caret in the last stanza: Verse counts itself and writes the word of the story's language,
    // here Romanian. A second press takes the name away.
    await text.getByText('No name over this one.').click();
    const verse = page.getByRole('button', { name: 'Verse', exact: true });
    await verse.click();
    await expect(text.locator('.tmc-song-part').last()).toHaveText('Strofă 2');
    await expect(verse).toHaveAttribute('aria-pressed', 'true');
    await expect.poll(() => storedText(song.code)).toContain('**[Strofă 2]**');
    await verse.click();
    await expect(text.locator('.tmc-song-part')).toHaveCount(2);
    // Lyrics as people paste them.
    await page.keyboard.press('End');
    await page.keyboard.press('Enter');
    await page.keyboard.press('Enter');
    await text.evaluate((element) => {
      const data = new DataTransfer();
      data.setData('text/plain', '[Bridge]\nFour stops.\nThree.');
      element.dispatchEvent(
        new ClipboardEvent('paste', { clipboardData: data, bubbles: true, cancelable: true }),
      );
    });
    await expect(text.locator('.tmc-song-part').last()).toHaveText('Bridge');
    await expect.poll(() => storedText(song.code)).toContain('**[Bridge]**');
  });

  test('the writer adds a sound with a button and music by typing it', async ({ browser }) => {
    const page = await openEditor(browser, drama);
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await expect(text.locator('.tmc-play-sound')).toHaveCount(2);
    await text.getByText('It’s the sea.').click();
    await page.keyboard.press('End');
    await page.keyboard.press('Enter');
    await page.keyboard.type('MUSIC:');
    await page.keyboard.type('It stops.');
    await expect(text.locator('.tmc-play-sound')).toHaveCount(3);
    await expect(page.getByRole('button', { name: 'Music', exact: true })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    await page.keyboard.press('Enter');
    await page.getByRole('button', { name: 'Sound', exact: true }).click();
    await page.keyboard.type('Three knocks.');
    await expect.poll(() => storedText(drama.code)).toContain('**[Music]** It stops.');
    await expect.poll(() => storedText(drama.code)).toContain('**[Sound]** Three knocks.');
  });

  test('a reader sees each part’s name and each sound in its box, also on a phone', async ({
    browser,
  }) => {
    for (const width of [1440, 390]) {
      const songPage = await openAs(browser, 'teacher', readerAddress(song), width);
      await expect(songPage.getByText(/^Chapter \d+( of \d+)? · song lyrics$/)).toBeVisible();
      await expect(songPage.getByRole('group', { name: 'Chorus' })).toContainText('keep the light');
      await songPage.context().close();

      const dramaPage = await openAs(browser, 'teacher', readerAddress(drama), width);
      await expect(dramaPage.getByText(/^Chapter \d+( of \d+)? · an audio drama$/)).toBeVisible();
      const sound = dramaPage.locator('.tmc-play-sound').first();
      const word = await sound.locator('.tmc-play-sound-word').boundingBox();
      const line = await sound.locator('.tmc-play-sound-text').boundingBox();
      // Beside each other on a computer, above each other on a phone.
      if (width === 1440) expect(line?.x).toBeGreaterThan((word?.x ?? 0) + 100);
      else expect(line?.y).toBeGreaterThan((word?.y ?? 0) + 12);
      expect(
        await dramaPage.evaluate(() => document.documentElement.scrollWidth),
      ).toBeLessThanOrEqual(width);
      await dramaPage.context().close();
    }
  });

  for (const [what, persona, address] of [
    ['the song in the editor', 'adult_writer', editorAddress(song)],
    ['the audio drama in the editor', 'adult_writer', editorAddress(drama)],
    ['the song for a reader', 'teacher', readerAddress(song)],
    ['the audio drama for a reader', 'teacher', readerAddress(drama)],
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
          await expect(page.locator('.tmc-song-part, .tmc-play-sound').first()).toBeVisible();
        });
        await page.close();
      }
    });
  }

  test('the new lines keep to the look rules', async ({ browser }) => {
    for (const chapter of [song, drama]) {
      const page = await openAs(browser, 'teacher', readerAddress(chapter));
      await expect(page.locator('.tmc-song-part, .tmc-play-sound').first()).toBeVisible();
      await page.waitForLoadState('networkidle');
      // The chapter's own column is left out, as in the play reader's test.
      const issues = (await findLookIssues(page)).filter(
        (issue) => !issue.element.includes('div[chapter-page] '),
      );
      expect(issues.map((issue) => `${issue.property} ${issue.value} on ${issue.element}`)).toEqual(
        [],
      );
      await page.context().close();
    }
  });
});
