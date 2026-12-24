/**
 * A passage of a poem looks like a poem, in a real browser (story S1-E5-20; Robert, 23 Dec 2026,
 * 13:07 UTC: "whenever you're getting out poems, make sure they look like that").
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - the passage box on the home page and on Classics shows each line of a poem on
 *   its own line, without the stanza's number; a line too long for a phone goes on under itself, set
 *   in; prose stays one paragraph;
 * - "Discuss in the forums" quotes a stanza with its lines, and the posted thread shows them;
 * - a quote card takes the lines the reader selected, with the empty line between two stanzas;
 * - the two pages pass axe and don't scroll sideways at 390, 768 and 1440 px, day and night, in
 *   Romanian and English.
 * Test data: adult_writer's poem "Râul de test" (two stanzas, stored as the public-domain poems are:
 *   two spaces end a line) and one Book talk thread by teacher; removed before and after. The passage
 *   comes from the database's own landing_paragraphs() for that poem, so no other classic is picked.
 */
import { type Browser, type Locator, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const teacherId = '00000000-0000-4000-8000-000000000007';
const storySlug = 'raul-de-test-e2e';
const chapterCode = 'poemln01';
const chapterPath = `/s/${storySlug}/${chapterCode}`;
const threadTitle = 'The river poem e2e lines';
const firstStanza = [
  'The river runs beside the silent mill and carries every boat away',
  'until the evening bell is still',
  'and night has put the lamps to sleep.',
];
const secondStanza = ['The miller counts them one by one', 'and keeps the last for me.'];
const chapterBody = `I  \n${firstStanza.join('  \n')}\n\n${secondStanza.join('  \n')}`;

/**
 * A robot's name for the two pages. The server sends a person's browser the first passage inside
 * the page (server/start-data.ts), so the browser never asks for it; a robot's page has to ask, and
 * showPassage() can answer with the poem.
 */
const robotName = 'poem-passages-test-bot';

/** Removes the poem, its cards and the thread, and puts teacher back in Romanian. */
function cleanUp() {
  runSql(`delete from public.forum_threads where title = '${threadTitle}';
    delete from public.quote_cards where user_id = '${teacherId}';
    delete from public.rate_limit_events where user_id = '${teacherId}';
    delete from public.chapters where code = '${chapterCode}';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'teacher';`);
}

/** The poem with one published chapter. Its layout is prose, so only the text says it is verse. */
function seedPoem() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${storySlug}', 'Râul de test', 'x', 'en',
      (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, '${chapterCode}', 1, 'One', 'x', 40, 'published', 'One', '${chapterBody}', 40, now()
    from public.stories where slug = '${storySlug}';`);
}

/** The passage as landing_paragraphs() takes it out of the poem. */
function firstPassage(): string {
  return runSql(`select passage from public.landing_paragraphs((select published_body
    from public.chapters where code = '${chapterCode}'), false) order by place limit 1;`).trim();
}

/** Answers landing_passage() with one passage on every page of this browser tab. */
async function showPassage(page: Page, passage: string) {
  const answer = {
    passage,
    story_slug: storySlug,
    story_title: 'Râul de test',
    author: 'Autor',
    chapter_code: chapterCode,
    chapter_title: 'One',
    choices: [],
  };
  await page.route('**/rest/v1/rpc/landing_passage', (route) => route.fulfill({ json: answer }));
}

/** The passage box: the one quote on the page that holds the words. */
function passageBox(page: Page, words: string): Locator {
  return page.locator('blockquote').filter({ hasText: words }).first();
}

/** Where each line of a drawn poem starts: its words, its top and how many text rows it takes. */
async function drawnLines(box: Locator) {
  // The server's own copy of the page also quotes the words, as plain text, until the page starts;
  // wait for the lines the page itself draws.
  await expect(box.locator('.tmc-poem-line').first()).toBeVisible();
  return box.locator('.tmc-poem-line').evaluateAll((lines) =>
    lines.map((line) => {
      const range = document.createRange();
      range.selectNodeContents(line);
      const rows = Array.from(range.getClientRects());
      return {
        words: line.textContent,
        top: line.getBoundingClientRect().top,
        rows: rows.length,
        firstLeft: rows[0]?.left ?? 0,
        secondLeft: rows[1]?.left ?? 0,
      };
    }),
  );
}

/** Opens a page as teacher, in English. */
async function openAsTeacher(browser: Browser, path: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = 'teacher';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  const page = await context.newPage();
  await page.goto(path);
  await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
  await page.waitForLoadState('networkidle');
  return page;
}

/** Selects from one paragraph of the chapter to another, as a reader dragging over them would. */
async function selectParagraphs(page: Page, first: number, last: number) {
  await page.evaluate(
    ([firstIndex, lastIndex]) => {
      const paragraphs = document.querySelectorAll('[data-protected-text] p');
      const start = paragraphs[firstIndex];
      const end = paragraphs[lastIndex];
      if (start === undefined || end === undefined) throw new Error('No such paragraph.');
      const range = document.createRange();
      range.setStart(start, 0);
      range.setEnd(end, end.childNodes.length);
      window.getSelection()?.removeAllRanges();
      window.getSelection()?.addRange(range);
    },
    [first, last] as const,
  );
}

test.describe('a passage of a poem looks like a poem (S1-E5-20)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedPoem);
  test.afterAll(cleanUp);
  test.use({ userAgent: robotName });

  for (const address of ['/', '/classics']) {
    test(`each line stands on its own line on ${address}`, async ({ page }) => {
      await showPassage(page, firstPassage());
      await page.setViewportSize({ width: 390, height: 844 });
      await page.goto(address);
      const box = passageBox(page, 'until the evening bell is still');
      await expect(box).toBeVisible();
      const lines = await drawnLines(box);
      expect(lines.map((line) => line.words)).toEqual(firstStanza);
      // Each line starts under the one before it.
      const tops = lines.map((line) => line.top);
      expect(tops).toEqual([...tops].sort((one, other) => one - other));
      expect(new Set(tops).size).toBe(lines.length);
      // The long first line goes on under itself, set in.
      expect(lines[0]?.rows).toBeGreaterThan(1);
      expect(lines[0]?.secondLeft).toBeGreaterThan(lines[0]?.firstLeft ?? 0);
    });
  }

  test('a passage of prose stays one paragraph', async ({ page }) => {
    await showPassage(page, 'It was a bright cold day, and the clocks were striking thirteen.');
    await page.goto('/');
    const box = passageBox(page, 'It was a bright cold day');
    await expect(box.locator('p')).toHaveCount(1);
    await expect(box.locator('.tmc-poem-line')).toHaveCount(0);
  });

  test('a forum thread quotes the stanza with its lines', async ({ browser }) => {
    const page = await openAsTeacher(browser, chapterPath);
    await selectParagraphs(page, 1, 1);
    await page.getByRole('button', { name: 'Discuss in the forums' }).click();
    const post = page.getByRole('textbox', { name: 'First post' });
    await expect(post).toHaveValue(new RegExp(`^> ${secondStanza.join(' {2}\\n> ')}\\n\\n`));
    await page.getByLabel('Title').fill(threadTitle);
    await page.getByRole('button', { name: 'Post the thread' }).click();
    await expect(page.getByRole('heading', { level: 1, name: threadTitle })).toBeVisible();
    const quote = page.locator('#post-1 blockquote');
    await expect(quote.locator('br')).toHaveCount(1);
    expect((await quote.innerText()).trim()).toBe(secondStanza.join('\n'));
    await page.context().close();
  });

  test('a quote card keeps the lines and the space between stanzas', async ({ browser }) => {
    const page = await openAsTeacher(browser, chapterPath);
    await selectParagraphs(page, 0, 1);
    await page.getByRole('button', { name: 'Quote card', exact: true }).click();
    const dialog = page.getByRole('dialog', { name: 'Quote card' });
    await expect(dialog.getByLabel('Alt text for the image')).toHaveValue(
      new RegExp(`${firstStanza.join('\\n')}\\n\\n${secondStanza.join('\\n')}`),
    );
    await page.context().close();
  });

  test('axe: the two pages with a poem', async ({ browser }) => {
    test.setTimeout(240_000);
    const context = await browser.newContext({ userAgent: robotName });
    const page = await context.newPage();
    await showPassage(page, firstPassage());
    for (const view of everyView(['/', '/classics'])) {
      await checkScreen(page, view, async (opened) => {
        await expect(passageBox(opened, 'until the evening bell is still')).toBeVisible();
      });
    }
    await context.close();
  });
});
