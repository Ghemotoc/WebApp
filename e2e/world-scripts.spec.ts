/**
 * End-to-end tests for the story fonts of other writing systems (FONTS-SCRIPTS; Robert, 18 Dec
 * 2026: the Asian classics need fonts of their own, not the device's).
 *
 * What it covers:
 * - a Classical Chinese chapter (lzh) carries its language and draws in Noto Serif TC, the
 *   Traditional face, which the :lang rules in src/styles/fonts.css put first;
 * - a Japanese chapter draws in Noto Serif JP;
 * - a Hindi chapter draws in Noto Serif Devanagari;
 * - a Romanian chapter downloads none of them: the Chinese, Japanese and Korean stylesheet isn't
 *   even fetched (src/lib/scriptFonts.ts).
 * The texts are synthetic. Personas: adult_writer (the writer), teacher (an adult reader).
 */
import { type Browser, type Page } from '@playwright/test';

import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const chineseAddress = '/s/scripts-e2e-chinese/scre2e01';
const japaneseAddress = '/s/scripts-e2e-japanese/scre2e02';
const hindiAddress = '/s/scripts-e2e-hindi/scre2e03';
const romanianAddress = '/s/scripts-e2e-romanian/scre2e04';

/** Removes this spec's stories (their chapters go with them). */
function cleanUp() {
  runSql(`delete from public.stories where slug like 'scripts-e2e-%';`);
}

/** What one seeded story is: its address parts, its language, its title and one line of text. */
interface SeededStory {
  slug: string;
  language: string;
  title: string;
  code: string;
  line: string;
}

/** A story in one language with one published chapter of three paragraphs. */
function seedStory({ slug, language, title, code, line }: SeededStory) {
  const body = `${line}\n\n${line}\n\n${line}`;
  runSql(`
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${writerId}', '${slug}', '${title}', '${line}', '${language}',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      status, published_title, published_body, first_published_at)
    select id, user_id, '${code}', 1, '${title}', '${body}', 'published', '${title}', '${body}', now()
    from public.stories where slug = '${slug}';`);
}

/** Opens an address as a signed-in reader in a fresh 1440 px browser. */
async function openAsReader(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  const page = await context.newPage();
  await page.goto(address);
  await expect(page.locator('.tmc-chapter-text')).toBeVisible();
  return page;
}

/**
 * The families of the font faces that have finished loading on the page, once the browser has
 * settled the text's fonts.
 *
 * @returns the family names, without quotes
 */
async function loadedFamilies(page: Page): Promise<string[]> {
  return page.evaluate(async () => {
    await document.fonts.ready;
    return [...document.fonts]
      .filter((face) => face.status === 'loaded')
      .map((face) => face.family.replaceAll('"', ''));
  });
}

/**
 * Waits until a face of this family has loaded: the Chinese, Japanese and Korean faces arrive
 * with a stylesheet fetched after the first render, so document.fonts.ready alone can settle early.
 */
async function expectFontLoaded(page: Page, family: string) {
  await expect.poll(async () => (await loadedFamilies(page)).includes(family)).toBe(true);
}

test.describe('Story fonts for other writing systems (FONTS-SCRIPTS)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory({
      slug: 'scripts-e2e-chinese',
      language: 'lzh',
      title: '靜夜思',
      code: 'scre2e01',
      line: '床前明月光，疑是地上霜。舉頭望明月，低頭思故鄉。',
    });
    seedStory({
      slug: 'scripts-e2e-japanese',
      language: 'ja',
      title: '古池',
      code: 'scre2e02',
      line: '古池や蛙飛び込む水の音。',
    });
    seedStory({
      slug: 'scripts-e2e-hindi',
      language: 'hi',
      title: 'दीपक',
      code: 'scre2e03',
      line: 'शाम को समुद्र शांत था और दीपक जल उठा।',
    });
    seedStory({
      slug: 'scripts-e2e-romanian',
      language: 'ro',
      title: 'Farul',
      code: 'scre2e04',
      line: 'Marea era liniștită seara.',
    });
  });
  test.afterAll(cleanUp);

  test('a Classical Chinese chapter draws in the Traditional Chinese face', async ({ browser }) => {
    const page = await openAsReader(browser, chineseAddress);
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'lzh');
    await expectFontLoaded(page, 'Noto Serif TC Variable');
    await page.context().close();
  });

  test('a Japanese chapter draws in the Japanese face', async ({ browser }) => {
    const page = await openAsReader(browser, japaneseAddress);
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'ja');
    await expectFontLoaded(page, 'Noto Serif JP Variable');
    await page.context().close();
  });

  test('a Hindi chapter draws in Noto Serif Devanagari', async ({ browser }) => {
    const page = await openAsReader(browser, hindiAddress);
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'hi');
    await expectFontLoaded(page, 'Noto Serif Devanagari Variable');
    await page.context().close();
  });

  test('a Romanian chapter fetches none of these fonts', async ({ browser }) => {
    const stylesheets: string[] = [];
    const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const page = await context.newPage();
    page.on('request', (request) => {
      if (request.url().includes('cjk-fonts')) stylesheets.push(request.url());
    });
    await page.goto(romanianAddress);
    await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('lang', 'ro');
    const families = await loadedFamilies(page);
    const storyFaces = ['TC', 'SC', 'JP', 'KR', 'Devanagari'].map(
      (script) => `Noto Serif ${script} Variable`,
    );
    expect(families.filter((family) => storyFaces.includes(family))).toEqual([]);
    expect(stylesheets).toEqual([]);
    await context.close();
  });
});
