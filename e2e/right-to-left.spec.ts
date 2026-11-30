/**
 * End-to-end tests for right-to-left stories (bundle RTL-1; Robert, 30 Nov 2026: Hebrew, Yiddish,
 * Arabic and Persian, Farsi and Dari, read and written right to left).
 *
 * What it proves:
 * - a Hebrew chapter passes axe and fits at 390, 768 and 1440 px, by day and at night, in Romanian
 *   and English, with nothing scrolling sideways;
 * - its text and title carry lang="he" and dir="rtl", the first line starts at the right edge,
 *   and Noto Serif Hebrew draws the letters Literata lacks;
 * - an Arabic chapter turns the same way and draws with Noto Naskh Arabic;
 * - a Romanian chapter is unchanged: no dir attribute, left to right;
 * - in the editor, the Hebrew chapter's title and text run right to left while the editor's own
 *   buttons keep the interface's direction.
 * The texts are synthetic. Personas: adult_writer (the writer), teacher (an adult reader).
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const hebrewAddress = '/s/rtl-e2e-hebrew/rtle2e01';
const arabicAddress = '/s/rtl-e2e-arabic/rtle2e02';
const romanianAddress = '/s/rtl-e2e-romanian/rtle2e03';

/** Removes this spec's stories (their chapters go with them). */
function cleanUp() {
  runSql(`delete from public.stories where slug like 'rtl-e2e-%';`);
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

/** Opens an address as a signed-in reader (or the writer) in a fresh 1440 px browser. */
async function openAs(
  browser: Browser,
  persona: 'teacher' | 'adult_writer',
  address: string,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * Whether a font face of this family has finished loading on the page.
 *
 * @returns true once the browser has downloaded and loaded the face
 */
async function hasLoadedFont(page: Page, family: string): Promise<boolean> {
  return page.evaluate(async (wanted) => {
    await document.fonts.ready;
    return [...document.fonts].some(
      (face) => face.family.replaceAll('"', '') === wanted && face.status === 'loaded',
    );
  }, family);
}

/**
 * How far the first paragraph's first letter sits from the paragraph's right edge, in px: near 0
 * when the line starts at the right, as a right-to-left line does.
 *
 * @returns the gap in px
 */
async function firstLetterGapFromRight(page: Page): Promise<number> {
  return page
    .locator('.tmc-chapter-text p')
    .first()
    .evaluate((paragraph) => {
      const walker = document.createTreeWalker(paragraph, NodeFilter.SHOW_TEXT);
      const text = walker.nextNode();
      if (text === null) return Number.POSITIVE_INFINITY;
      const range = document.createRange();
      range.setStart(text, 0);
      range.setEnd(text, 1);
      return paragraph.getBoundingClientRect().right - range.getBoundingClientRect().right;
    });
}

test.describe('Right-to-left stories (RTL-1)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory({
      slug: 'rtl-e2e-hebrew',
      language: 'he',
      title: 'המגדלור',
      code: 'rtle2e01',
      line: 'הים היה שקט והאור נדלק בערב.',
    });
    seedStory({
      slug: 'rtl-e2e-arabic',
      language: 'ar',
      title: 'المنارة',
      code: 'rtle2e02',
      line: 'كان البحر هادئا وأضاء النور في المساء.',
    });
    seedStory({
      slug: 'rtl-e2e-romanian',
      language: 'ro',
      title: 'Farul',
      code: 'rtle2e03',
      line: 'Marea era liniștită seara.',
    });
  });
  test.afterAll(cleanUp);

  everyView([hebrewAddress]).forEach((view) => {
    test(`${view.address} passes axe and fits at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('teacher')).session);
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(page.locator('.tmc-chapter-text')).toHaveAttribute('dir', 'rtl');
      await context.close();
    });
  });

  test('a Hebrew chapter runs right to left, in Noto Serif Hebrew', async ({ browser }) => {
    const page = await openAs(browser, 'teacher', hebrewAddress);
    const text = page.locator('.tmc-chapter-text');
    await expect(text).toHaveAttribute('lang', 'he');
    await expect(text).toHaveAttribute('dir', 'rtl');
    await expect(page.getByRole('heading', { level: 1, name: 'המגדלור' })).toHaveAttribute(
      'dir',
      'rtl',
    );
    // The first line starts at the right edge of its paragraph.
    expect(await firstLetterGapFromRight(page)).toBeLessThan(4);
    expect(await hasLoadedFont(page, 'Noto Serif Hebrew Variable')).toBe(true);
    await page.context().close();
  });

  test('an Arabic chapter runs right to left, in Noto Naskh Arabic', async ({ browser }) => {
    const page = await openAs(browser, 'teacher', arabicAddress);
    const text = page.locator('.tmc-chapter-text');
    await expect(text).toHaveAttribute('lang', 'ar');
    await expect(text).toHaveAttribute('dir', 'rtl');
    expect(await firstLetterGapFromRight(page)).toBeLessThan(4);
    expect(await hasLoadedFont(page, 'Noto Naskh Arabic Variable')).toBe(true);
    await page.context().close();
  });

  test('a Romanian chapter is unchanged: left to right, no Hebrew or Arabic font', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'teacher', romanianAddress);
    const text = page.locator('.tmc-chapter-text');
    await expect(text).toHaveAttribute('lang', 'ro');
    await expect(text).not.toHaveAttribute('dir', /.*/);
    expect(await hasLoadedFont(page, 'Noto Serif Hebrew Variable')).toBe(false);
    expect(await hasLoadedFont(page, 'Noto Naskh Arabic Variable')).toBe(false);
    await page.context().close();
  });

  test('in the editor, the Hebrew title and text run right to left, the buttons do not', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/write/s/rtl-e2e-hebrew/c/rtle2e01');
    const title = page.locator('#chapter-title');
    await expect(title).toHaveValue('המגדלור');
    await expect(title).toHaveAttribute('dir', 'rtl');
    await expect(page.locator('.tmc-chapter-text--editor')).toHaveAttribute('dir', 'rtl');
    // The editor's own controls stay in the interface's direction.
    const direction = await page
      .locator('main')
      .evaluate((main) => getComputedStyle(main).direction);
    expect(direction).toBe('ltr');
    await page.context().close();
  });
});
