/**
 * The web teaser and link previews (story S1-E4-04; board 3.8; Q6, Q13 option B, Q35, Q36).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first). The
 * pages come from the production build through `vite preview`, whose Pages Functions plugin runs
 * the same server/link-preview.ts as Cloudflare does for /s/….
 * What it proves:
 * - a signed-out visitor on a shared chapter sees the story (title, pen name, blurb), the first
 *   part up to 40 words (TRIAL-WALL, 23 Nov 2026; 600 before) and never the rest, then the
 *   prompt to log in; a signed-in
 *   reader gets the whole chapter;
 * - on a 16+ story (INDEX-16; Robert, 16 Dec 2026, 18:10 UTC) a visitor opens the story page,
 *   and a chapter asks "I'm 18 or over" first, as on an 18+ story, with no text before the answer;
 * - on an 18+ story (CALM-9m; Robert, 23 Nov 2026, 09:04 UTC) a visitor opens the story page,
 *   and a chapter asks "I'm 18 or over" first: no text before the answer, the teaser after it,
 *   and the answer stays in the browser for the next chapter;
 * - the HTML a link preview reads carries the Open Graph tags (title, pen name, blurb, the cover's
 *   colour), a writer's chapter pages carry noindex (GROWTH-4) and the teaser only, story pages are
 *   indexable and carry JSON-LD
 *   without chapter text, and a 16+ story's tags hold its title only;
 * - axe finds nothing serious in all 12 views of the teaser and the notice, nothing scrolls
 *   sideways, and the teaser draws no doodle at 390, 768 and 1440 px.
 * Test data: two chapters on adult_writer's seed story; removed, and the story put back, after.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import {
  checkScreen,
  everyView,
  LANGUAGE_STORAGE_KEY,
  screenWidths,
} from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const chapterAddress = `/s/${slug}/teasere1`;
const writerId = '00000000-0000-4000-8000-000000000001';
const teacherId = '00000000-0000-4000-8000-000000000007';
/** The public-domain author this spec gives the story when it needs an Adult classic. */
const classicAuthorId = 'e2e00000-0000-4000-8000-000000000602';

/** A 648-word chapter: 300 words, 248 words, then 100 words of "ultimul" that the teaser leaves out. */
const longChapter = `repeat('Bunica notează vremea. ', 100) || chr(10) || chr(10)
  || repeat('Vântul bate dinspre munte. ', 62) || chr(10) || chr(10) || repeat('ultimul ', 100)`;

/** Removes this spec's chapters and puts the seed story back as it was. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`update public.stories set rating = 'all_ages', first_published_at = null,
    classic_author_id = null where id = '${storyId}';`);
  runSql(`delete from public.classic_authors where id = '${classicAuthorId}';`);
}

/** Two published chapters, the first one long, on a story readers can find. */
function seedChapters() {
  cleanUp();
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    values
      ('${storyId}', '${writerId}', 'teasere1', 1, 'Caietele bunicii', 'x', 650, 'published',
        'Caietele bunicii', ${longChapter}, 650, now()),
      ('${storyId}', '${writerId}', 'teasere2', 2, 'Vântul', 'x', 2, 'published',
        'Vântul', 'Vântul se întoarce.', 3, now());`);
  runSql(`update public.stories set first_published_at = now() where id = '${storyId}';`);
}

/** Gives the story a rating that hides it from visitors. */
function rateStory(rating: '16_plus' | '18_plus') {
  runSql(`update public.stories set rating = '${rating}' where id = '${storyId}';`);
}

/** Turns the seed story into an Adult classic: the only Adult work a visitor may read. */
function makeAdultClassic() {
  runSql(`insert into public.classic_authors (id, name, died_year)
    values ('${classicAuthorId}', 'Maria Test', 1900) on conflict (id) do nothing;`);
  runSql(`update public.stories set rating = '18_plus', classic_author_id = '${classicAuthorId}'
    where id = '${storyId}';`);
}

/** Opens an address in English as a visitor who isn't logged in. */
async function openAsVisitor(page: Page, address: string) {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(address);
}

/** A signed-in adult reader's page, in English. */
async function openAsReader(browser: Browser, address: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${teacherId}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('the web teaser and link previews (S1-E4-04)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedChapters);
  test.afterAll(() => {
    cleanUp();
    runSql(`update public.profiles set locale = 'ro' where id = '${teacherId}';`);
  });

  test('a visitor reads the story card and the first part, then is asked to log in', async ({
    page,
  }) => {
    await openAsVisitor(page, chapterAddress);
    // The story card: the title as the page's heading, the pen name and the blurb.
    await expect(page.getByRole('heading', { level: 1, name: 'Stația meteo' })).toBeVisible();
    await expect(page.getByText('Shared with you · chapter 1', { exact: true })).toBeVisible();
    await expect(page.getByText('Lia Scrie').first()).toBeVisible();
    // In the page's main part: the footer's story statement repeats the blurb (CALM-9s).
    await expect(
      page.getByRole('main').getByText('Bunica mea notează vremea în fiecare dimineață'),
    ).toBeVisible();
    // The chapter: its heading and the first 40 words of the first paragraph, never the rest
    // (TRIAL-WALL: a short preview, then sign in).
    await expect(page.getByRole('heading', { level: 2, name: 'Caietele bunicii' })).toBeVisible();
    await expect(page.getByText('You’re reading the first part')).toBeVisible();
    await expect(page.locator('.tmc-chapter-text p')).toHaveCount(1);
    expect(await page.content()).not.toContain('Vântul bate');
    expect(await page.content()).not.toContain('ultimul');
    // The prompt.
    await expect(page.getByText('1 more chapter')).toBeVisible();
    await expect(page.getByRole('heading', { level: 2, name: 'Log in to read on' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Log in' }).last()).toHaveAttribute(
      'href',
      '/sign-in',
    );
  });

  test('a signed-in reader still reads the whole chapter (Q35)', async ({ browser }) => {
    const page = await openAsReader(browser, chapterAddress);
    await expect(page.locator('.tmc-chapter-text p')).toHaveCount(3);
    await expect(page.getByText('ultimul ultimul').first()).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Log in to read on' })).toHaveCount(0);
  });

  test('16+: the story page opens for a visitor, and a chapter asks first (INDEX-16)', async ({
    page,
  }) => {
    rateStory('16_plus');
    // INDEX-16 (Robert, 16 Dec 2026, 18:10 UTC): a 16+ story's page opens like any story's, so
    // search engines can list it.
    await openAsVisitor(page, `/s/${slug}`);
    await expect(page.getByRole('heading', { level: 1, name: 'Stația meteo' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'No preview for this story' })).toHaveCount(0);
    // A visitor counts as under 16, so a chapter asks the 18+ question and holds no text (Q6).
    await page.goto(chapterAddress);
    await expect(page.getByRole('heading', { name: 'For mature readers' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveCount(0);
    expect(await page.content()).not.toContain('ultimul ultimul');
  });

  test('18+ by a member: the story page opens, and a chapter asks to log in or join (S1-E10-15)', async ({
    page,
  }) => {
    rateStory('18_plus');
    // The story page opens like any other story's.
    await openAsVisitor(page, `/s/${slug}`);
    await expect(page.getByRole('heading', { level: 1, name: 'Stația meteo' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'No preview for this story' })).toHaveCount(0);
    // A yes given earlier in this browser opens nothing: the work is for signed-in members
    // (Robert, 22 Dec 2026, 23:46 UTC).
    await page.evaluate(() => localStorage.setItem('visitor-said-adult', 'yes'));
    await page.goto(chapterAddress);
    await expect(page.getByRole('heading', { name: 'For mature readers' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveCount(0);
    expect(await page.content()).not.toContain('Bunica notează vremea.');
    await expect(page.locator('main')).not.toContainText('18+');
    await expect(page.getByRole('button', { name: /18/ })).toHaveCount(0);
    const next = `?next=${encodeURIComponent(chapterAddress)}`;
    const notice = page.getByRole('region', { name: 'For mature readers' });
    await expect(notice.getByRole('link', { name: 'Join free' })).toHaveAttribute(
      'href',
      `/sign-up${next}`,
    );
    await expect(notice.getByRole('link', { name: 'Log in' })).toHaveAttribute(
      'href',
      `/sign-in${next}`,
    );
  });

  test('18+ classic: a no keeps the text closed, a yes opens it whole (S1-E10-15)', async ({
    page,
  }) => {
    makeAdultClassic();
    await openAsVisitor(page, chapterAddress);
    await expect(page.getByRole('heading', { name: 'For mature readers' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveCount(0);
    expect(await page.content()).not.toContain('Bunica notează vremea.');
    // No: the text stays closed and the way back is there.
    await page.getByRole('button', { name: 'I’m under 18' }).click();
    await expect(
      page.getByText('This text is for older readers, so it stays closed.'),
    ).toBeVisible();
    await expect(page.getByRole('link', { name: 'Back to the story' })).toBeVisible();
    await expect(page.locator('.tmc-chapter-text')).toHaveCount(0);
    // Asked again, yes: a classic opens whole, without an account.
    await page.reload();
    await page.getByRole('button', { name: 'I’m 18 or over, show it' }).click();
    await expect(page.locator('.tmc-chapter-text')).toBeVisible();
    await expect(page.getByText('ultimul ultimul').first()).toBeVisible();
    // The answer stays in this browser: the page opened again doesn't ask.
    await page.reload();
    await expect(page.locator('.tmc-chapter-text')).toBeVisible();
    await expect(page.getByRole('heading', { name: 'For mature readers' })).toHaveCount(0);
  });

  test('a shared link’s HTML carries the preview, story pages are indexable and a writer’s chapters are not', async ({
    request,
  }) => {
    // A writer's chapter: Open Graph tags, kept out of search engines (GROWTH-4; Robert, 26 Nov
    // 2026, 19:45 UTC: only the book page), no structured data, and only the teaser's words.
    const chapter = await request.get(chapterAddress);
    const chapterHtml = await chapter.text();
    expect(chapterHtml).toContain(
      '<meta property="og:title" content="Stația meteo · Caietele bunicii">',
    );
    expect(chapterHtml).toMatch(
      // NEWLOOK-13b, canvas Version 48: the chapter, its story, the writer, then what to do.
      /<meta property="og:description" content="Caietele bunicii din Stația meteo, de Lia Scrie\. Citește gratuit pe [^"]+\.">/,
    );
    expect(chapterHtml).toMatch(
      /<meta property="og:image" content="http[^"]+\/link-previews\/sky\.png">/,
    );
    expect(chapterHtml).toContain('<meta name="robots" content="noindex">');
    expect(chapter.headers()['x-robots-tag']).toBe('noindex');
    expect(chapterHtml).not.toContain('application/ld+json');
    expect(chapterHtml).not.toContain('Vântul bate');
    // The picture it names is served.
    const image = await request.get('/link-previews/sky.png');
    expect(image.headers()['content-type']).toBe('image/png');
    // A story page: indexable, with JSON-LD naming the title, blurb, pen name, category and tags.
    const story = await request.get(`/s/${slug}`);
    const storyHtml = await story.text();
    expect(story.headers()['x-robots-tag']).toBeUndefined();
    // A story in a story category is a Book; the writer links to their profile (CALM-9s).
    expect(storyHtml).toContain('"@type":"Book"');
    expect(storyHtml).toMatch(
      /"author":\{"@type":"Person","name":"Lia Scrie","url":"[^"]+\/u\/[^"]+"\}/,
    );
    expect(storyHtml).not.toContain('Vântul bate');
    // A 16+ story: the same details as any story, never its rating (S1-E11-36).
    rateStory('16_plus');
    const sixteenHtml = await (await request.get(chapterAddress)).text();
    expect(sixteenHtml).toContain(
      '<meta property="og:title" content="Stația meteo · Caietele bunicii">',
    );
    expect(sixteenHtml).toMatch(
      // NEWLOOK-13b, canvas Version 48: the chapter, its story, the writer, then what to do.
      /<meta property="og:description" content="Caietele bunicii din Stația meteo, de Lia Scrie\. Citește gratuit pe [^"]+\.">/,
    );
    // The rating as a word on its own: a time stamp's "…816+00:00" in the page's data isn't one.
    expect(sixteenHtml).not.toMatch(/(?<!\d)16\+/);
    expect(sixteenHtml).not.toContain('Vântul bate');
    // An 18+ story: the same, with "For mature readers" and still no rating. Its story page
    // describes it with the story statement (CALM-9s): the sentence, then the mature note.
    rateStory('18_plus');
    const eighteenHtml = await (await request.get(`/s/${slug}`)).text();
    expect(eighteenHtml).toMatch(
      // FOOTER-READ (Robert, 27 Nov 2026): "Citește gratuit [titlu] … de [scriitor] … pe [site]."
      /<meta name="description" content="Citește gratuit Stația meteo[^"]* de Lia Scrie,? pe [^".]+\. Pentru cititori maturi\. Bunica mea/,
    );
    // NEWLOOK-13b, canvas Version 48: the card's line starts with the blurb and ends with what to do.
    expect(eighteenHtml).toMatch(
      /<meta property="og:description" content="Bunica mea[^"]* pentru cititori maturi, de Lia Scrie\. Citește pe [^"]+\.">/,
    );
    // As above: "dateModified" can end in "…18+00:00", which is a time, not the rating.
    expect(eighteenHtml).not.toMatch(/(?<!\d)18\+/);
  });

  test('axe in all 12 views of the teaser and the notice; no doodle drawn', async ({ browser }) => {
    test.setTimeout(240_000);
    const context = await browser.newContext();
    for (const view of everyView([chapterAddress])) {
      const page = await context.newPage();
      await test.step(`teaser at ${view.width} px, ${view.theme}, ${view.language}`, async () => {
        await checkScreen(page, view);
        await expect(page.locator('.tmc-chapter-text')).toBeVisible();
        await expectNoDoodles(page);
      });
      await page.close();
    }
    rateStory('16_plus');
    for (const width of screenWidths) {
      const page = await context.newPage();
      await test.step(`16+ question at ${width} px`, async () => {
        await checkScreen(page, { address: chapterAddress, width, theme: 'light', language: 'en' });
        await expect(page.getByRole('heading', { name: 'For mature readers' })).toBeVisible();
      });
      await page.close();
    }
    // The two notices before an 18+ chapter, day and night: log in or join before a member's work,
    // the question before a classic (CALM-9m, S1-E10-15).
    const notices = [
      { name: 'a member’s 18+ work', prepare: () => rateStory('18_plus'), button: 'Join free' },
      { name: 'an 18+ classic', prepare: makeAdultClassic, button: 'I’m under 18' },
    ];
    for (const notice of notices) {
      notice.prepare();
      for (const width of screenWidths) {
        for (const theme of ['light', 'night'] as const) {
          const page = await context.newPage();
          await test.step(`${notice.name} at ${width} px, ${theme}`, async () => {
            await checkScreen(page, { address: chapterAddress, width, theme, language: 'en' });
            await expect(
              page.locator('main').getByText(notice.button, { exact: true }),
            ).toBeVisible();
          });
          await page.close();
        }
      }
    }
    await context.close();
  });
});
