/**
 * The writer dashboard on /write, in a real browser (story S1-E3-07; board D01, NEWLOOK-7a).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "How readers respond" shows reads, likes and notes for every story, and the open story row
 *   shows them per chapter (criterion 1);
 * - a count from fewer than 5 readers reads "fewer than 5" (criterion 2);
 * - the page names no reader who opened a chapter: only the commenter, whose words are public
 *   under the chapter, appears (criterion 3);
 * - "Lines readers loved" (bundle IDEAS-1, part d) shows the chapter's most-loved line;
 * - the figures open on "Last 30 days" and "All time" changes them; "Not published yet" lists the
 *   draft with an Edit link and "Continue chapter 2" in the header opens it;
 * - board D01 (user story 5.1): the lead line, "New story" and "Story Atlas" in the header, the
 *   story row's meta line, and the page's two wide adverts;
 * - axe finds nothing serious, nothing scrolls sideways and no doodle is drawn at 390, 768
 *   and 1440 px;
 * - "Inbox" opens /write/comments: every comment newest first, 20 at a time with "Show older",
 *   each naming its story and chapter; comments written at the same moment are all shown, and
 *   the story picker keeps its place and focus while another story loads (bundle GAPS-5 and its
 *   break test, 10 Nov 2026).
 * Test data: a story by the editor persona (…12, which no other spec writes with) with one
 * published chapter and one draft; reading places, likes, follows and a comment from seeded
 * personas. All removed afterwards.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000012';
const storySlug = 'dashboard-e2e';
const publishedCode = 'tablou01';
const draftCode = 'tablou02';
/** A second published story, added only for the story picker's test. */
const secondStorySlug = 'dashboard-e2e-second';
const secondStoryCode = 'tablou03';
/** Seeded readers by number (…02, …03, …07, …08, …09, …10). */
const readers = [2, 3, 7, 8, 9, 10];

/** A persona's ID from its number. */
function personaId(personaNumber: number): string {
  return `00000000-0000-4000-8000-${String(personaNumber).padStart(12, '0')}`;
}

/** Removes the spec's story with its numbers, and the writer's followers. */
function cleanUp() {
  runSql(`delete from public.comments where chapter_id in
      (select id from public.chapters where code in ('${publishedCode}', '${draftCode}'));
    delete from public.chapter_likes where chapter_id in
      (select id from public.chapters where code = '${publishedCode}');
    delete from public.reading_positions where chapter_id in
      (select id from public.chapters where code = '${publishedCode}');
    delete from public.chapters where code in ('${publishedCode}', '${draftCode}');
    delete from public.stories where slug in ('${storySlug}', '${secondStorySlug}');
    delete from public.follows_users where followed_user_id = '${writerId}';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** The story, its two chapters and readers' numbers: 12 reads, 3 of 6 at the end, 3 likes. */
function seedDashboard() {
  cleanUp();
  const places = readers
    .map((reader, index) => `('${personaId(reader)}', ${index < 3 ? 100 : 30})`)
    .join(', ');
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('${writerId}', '${storySlug}', 'Tabloul din pod', 'O poveste despre un tablou.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, '${publishedCode}', 1, 'Podul', 'x', 3, 'published', 'Podul',
      'Era praf peste tot.', 3, now() - interval '3 days' from public.stories where slug = '${storySlug}';
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count)
    select id, user_id, '${draftCode}', 2, 'Rama', 'Rama era aurie.', 3
    from public.stories where slug = '${storySlug}';
    insert into public.chapter_reads (chapter_id, read_on, total)
    select id, (now() at time zone 'Europe/Bucharest')::date, 12 from public.chapters where code = '${publishedCode}';
    insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind)
    select place.user_id::uuid, chapters.story_id, chapters.id, place.percent, 'computer'
    from public.chapters, (values ${places}) as place (user_id, percent)
    where chapters.code = '${publishedCode}';
    insert into public.chapter_likes (user_id, chapter_id)
    select liker::uuid, chapters.id from public.chapters,
      unnest(array['${personaId(2)}', '${personaId(3)}', '${personaId(7)}']) as liker
    where chapters.code = '${publishedCode}';
    insert into public.follows_users (user_id, followed_user_id)
    select follower::uuid, '${writerId}' from unnest(array['${personaId(2)}', '${personaId(3)}',
      '${personaId(7)}', '${personaId(8)}', '${personaId(9)}']) as follower;
    insert into public.comments (user_id, chapter_id, body, paragraph_key, paragraph_number)
    select '${personaId(7)}', id, 'Ce praf frumos!', public.paragraph_key_of('Era praf peste tot.'), 1
    from public.chapters where code = '${publishedCode}';
    insert into public.paragraph_shares (chapter_id, paragraph_key, shared_on, total)
    select id, public.paragraph_key_of('Era praf peste tot.'), current_date, 7
    from public.chapters where code = '${publishedCode}';`);
}

/** Opens /write as the writer, in English. */
async function openDashboard(browser: Browser, width = 1440): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('editor')).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    'en',
  ] as const);
  const page = await context.newPage();
  // Reduce motion turns off the page's fade-in, so axe measures the colours the page settles on
  // (as checkScreen does): mid-fade, the eyebrow read as low contrast in the bundle 5 full run.
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/write');
  await expect(page.getByRole('heading', { level: 2, name: 'How readers respond' })).toBeVisible();
  return page;
}

/** A figure (its list item), found by its label inside "How readers respond" (board D01). */
function tileValue(page: Page, label: string) {
  return page
    .getByRole('region', { name: 'How readers respond' })
    .getByText(label, { exact: true })
    .locator('xpath=..');
}

test.describe('The writer dashboard', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedDashboard);
  test.afterAll(cleanUp);

  test('the figures show totals, with "fewer than 5" for small counts', async ({ browser }) => {
    const page = await openDashboard(browser);
    await expect(tileValue(page, 'Reads')).toContainText('12');
    await expect(tileValue(page, 'Likes')).toContainText('fewer than 5');
    await expect(tileValue(page, 'Notes')).toContainText('fewer than 5');
    // "Totals only" on the card, the why in its i (canvas Version 41).
    await expect(page.getByText('Totals only', { exact: true })).toBeVisible();
    await page.getByRole('button', { name: 'About totals only' }).hover();
    await expect(page.getByText(/^Writers never see who read\./)).toBeVisible();
    await page.context().close();
  });

  test('the open story row has a table of numbers per chapter', async ({ browser }) => {
    const page = await openDashboard(browser);
    // Board D01: the first story with a chapter out opens by itself, with its table.
    const table = page.getByRole('region', { name: /Numbers per chapter for Tabloul din pod/ });
    const published = table.getByRole('row', { name: /1 · Podul/ });
    await expect(published.getByRole('cell')).toHaveText([
      /^Published · /,
      '12',
      'fewer than 5',
      'fewer than 5',
    ]);
    await expect(table.getByRole('row', { name: /2 · Rama/ })).toContainText('Draft');
    await page.context().close();
  });

  test('the page names no reader, only the public comment', async ({ browser }) => {
    const page = await openDashboard(browser);
    const comments = page.getByRole('region', { name: 'Latest notes and comments' });
    await expect(comments.getByText('“Ce praf frumos!”')).toBeVisible();
    await expect(
      // The link's name is its visible words (WCAG 2.5.3): the quote, then who, where and when.
      comments.getByRole('link', {
        name: /^“Ce praf frumos!”.* comment on Tabloul din pod, chapter 1 · /,
      }),
    ).toHaveAttribute('href', `/s/${storySlug}/${publishedCode}#comments-heading`);
    // The readers who only opened or liked the chapter are nowhere on the page.
    for (const handle of ['teen_17', 'kid_14_ok', 'owner', 'admin', 'moderator']) {
      await expect(page.getByText(handle)).toHaveCount(0);
    }
    await page.context().close();
  });

  test('the period, the waiting draft and "Continue chapter 2"', async ({ browser }) => {
    const page = await openDashboard(browser);
    // Board D01 (user story 5.1): the figures open on the last 30 days.
    const period = page.getByRole('group', { name: 'Time period' });
    await expect(period.getByRole('radio', { name: 'Last 30 days' })).toBeChecked();
    // Each segment's radio lies over it (CompactSegments, NEWLOOK-7a), so the radio is pressed.
    await period.getByRole('radio', { name: 'All time' }).click();
    await expect(period.getByRole('radio', { name: 'All time' })).toBeChecked();
    await expect(tileValue(page, 'Reads')).toContainText('12');
    const waiting = page.getByRole('region', { name: 'Not published yet' });
    await expect(waiting.getByText('Tabloul din pod · chapter 2')).toBeVisible();
    await expect(
      waiting.getByRole('link', { name: 'Edit: Tabloul din pod · chapter 2' }),
    ).toBeVisible();
    await page.getByRole('link', { name: 'Continue chapter 2' }).click();
    await expect(page).toHaveURL(new RegExp(`/write/s/${storySlug}/c/${draftCode}$`));
    await page.context().close();
  });

  test('the header, the story row and the two adverts (board D01)', async ({ browser }) => {
    const page = await openDashboard(browser);
    // User story 5.1: the lead line, then Continue chapter 2, New story and Story Atlas.
    const header = page.locator('header').filter({ has: page.getByRole('heading', { level: 1 }) });
    await expect(
      header.getByText(/^One story\. Chapter 2 of Tabloul din pod is waiting/),
    ).toBeVisible();
    await expect(header.getByRole('link', { name: 'New story' })).toHaveAttribute(
      'href',
      '/write/new',
    );
    await expect(header.getByRole('link', { name: 'Story Atlas' })).toHaveAttribute(
      'href',
      '/plan',
    );
    // The open row's meta line: state, rating, chapters out and reads (the draft is in its table).
    const story = page.getByRole('article', { name: 'Tabloul din pod' });
    await expect(story).toContainText('Ongoing');
    await expect(story).toContainText('1 chapter out');
    await expect(story).toContainText('12 reads');
    await expect(story.getByRole('link', { name: /^See all stats/ })).toHaveAttribute(
      'href',
      `/write/stats/${storySlug}`,
    );
    // Two wide adverts: after the followers and drafts boxes, and after the comments (slots
    // write 1 and 2, which staff turn off or book in Sponsors › Placements).
    await expect(page.locator('[data-ad="wide"]')).toHaveCount(2);
    await page.context().close();
  });

  test('the followers line is named for its range and carries its numbers in a table', async ({
    browser,
  }) => {
    const page = await openDashboard(browser);
    // CALM-7b: the drawing is one named picture; a hidden table gives the same numbers.
    const plot = page.getByRole('img', { name: 'Followers over time, last 90 days' });
    await expect(plot).toBeVisible();
    await expect(
      page.getByRole('table', { name: 'Followers at the end of each week, last 90 days' }),
    ).toBeAttached();
    // Board D01: a shorter range switches to one point a day.
    const followers = page.getByRole('region', { name: 'Followers over time' });
    await followers
      .getByRole('group', { name: 'Time range' })
      .getByRole('radio', { name: '7 days' })
      .click();
    await expect(page.getByRole('img', { name: 'Followers over time, last 7 days' })).toBeVisible();
    const days = page.getByRole('table', { name: 'Followers at the end of each day, last 7 days' });
    await expect(days.getByRole('row')).toHaveCount(8);
    // The keyboard moves the tooltip: End shows the newest day, with five followers.
    const weekPlot = page.getByRole('img', { name: 'Followers over time, last 7 days' });
    await weekPlot.focus();
    await page.keyboard.press('End');
    await expect(weekPlot.locator('b')).toHaveText('5 followers');
    // "Table" swaps the drawing for the table itself.
    await followers
      .getByRole('group', { name: 'Show as' })
      .getByRole('radio', { name: 'Table' })
      .click();
    await expect(days).toBeVisible();
    await expect(followers.getByRole('img')).toHaveCount(0);
    await page.context().close();
  });

  test('"Lines readers loved" shows the most-loved line, as a total', async ({ browser }) => {
    const page = await openDashboard(browser);
    const section = page.getByRole('region', { name: 'Lines readers loved' });
    // Idea 1: the paragraph readers shared 7 times, with one note on it.
    const line = section.getByRole('figure');
    await expect(line).toContainText('“Era praf peste tot.”');
    await expect(line).toContainText(/^Tabloul din pod, chapter 1 · loved by /);
    // No reader's name is anywhere in the section.
    await expect(section.getByText('kid_14_ok')).toHaveCount(0);
    await page.context().close();
  });

  for (const width of [390, 768, 1440]) {
    test(`passes axe, fits and draws no doodle at ${width} px`, async ({ browser }) => {
      const page = await openDashboard(browser, width);
      await expect(page.getByRole('heading', { name: 'Followers over time' })).toBeVisible();
      // Reduce motion ends every animation at once, so axe measures the colours the screen
      // settles on, not a fade half-way through (as in e2e/support/accessibility.ts; FINAL-1).
      await page.emulateMedia({ reducedMotion: 'reduce' });
      const results = await new AxeBuilder({ page })
        .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
        .analyze();
      const serious = results.violations.filter(
        (violation) => violation.impact === 'serious' || violation.impact === 'critical',
      );
      expect(serious).toEqual([]);
      const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(pageWidth).toBeLessThanOrEqual(width);
      await expectNoDoodles(page);
      await page.context().close();
    });
  }
  test('"Inbox" opens every comment, a page at a time', async ({ browser }) => {
    // 21 older comments join the one already there, so the list needs a second page. All 21
    // were written at the very same moment: none may be skipped between the two pages (break
    // test, 10 Nov 2026).
    runSql(`insert into public.comments (user_id, chapter_id, body, created_at)
      select '${personaId(8)}', chapters.id, 'Comentariu vechi ' || age, now() - interval '1 hour'
      from public.chapters, generate_series(1, 21) as age
      where chapters.code = '${publishedCode}';`);
    const page = await openDashboard(browser);
    await page
      .getByRole('region', { name: 'Latest notes and comments' })
      // Board D01: "Inbox" at the box's top right; until the inbox (NEWLOOK-9a) it opens the
      // page of every comment (docs/board-fixes.md).
      .getByRole('link', { name: 'Inbox' })
      .click();
    await expect(page).toHaveURL(/\/write\/comments$/);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Comments on the chapters' }),
    ).toBeVisible();

    // The first page: 20 comments, the newest first, each with its story, chapter and Reply.
    const comments = page.getByRole('list', { name: 'Comments' }).getByTestId('writer-comment');
    await expect(comments).toHaveCount(20);
    await expect(comments.first()).toContainText('Ce praf frumos!');
    await expect(comments.first()).toContainText(/on chapter 1 of .+ · /);
    await expect(
      comments.first().getByRole('link', { name: /Reply to .* on chapter 1/ }),
    ).toHaveAttribute('href', `/s/${storySlug}/${publishedCode}#comments-heading`);
    // One story, so there is nothing to pick.
    await expect(page.getByLabel('Story')).toHaveCount(0);
    // Reduce motion ends every animation at once, so axe measures the colours the screen
    // settles on, not a fade half-way through (as in e2e/support/accessibility.ts; FINAL-1).
    await page.emulateMedia({ reducedMotion: 'reduce' });
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    expect(results.violations).toEqual([]);
    await expectNoDoodles(page);

    // "Show older" brings the rest and then goes away.
    await page.getByRole('button', { name: 'Show older' }).click();
    await expect(comments).toHaveCount(22);
    await expect(comments.filter({ hasText: 'Comentariu vechi' })).toHaveCount(21);
    await expect(page.getByRole('button', { name: 'Show older' })).toHaveCount(0);

    // On a phone nothing scrolls sideways.
    await page.setViewportSize({ width: 390, height: 900 });
    const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
    expect(pageWidth).toBeLessThanOrEqual(390);

    // A second published story brings the story picker. While the other story's list loads
    // (slowed here), the picker stays where it is and keeps the keyboard's focus.
    runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
        completion_status, rating, first_published_at, last_chapter_published_at)
      values ('${writerId}', '${secondStorySlug}', 'Altă poveste', 'x', 'ro',
        (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
      insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, status, published_title, published_body, published_word_count, first_published_at)
      select id, user_id, '${secondStoryCode}', 1, 'Unu', 'x', 1, 'published', 'Unu', 'Unu.', 1, now()
      from public.stories where slug = '${secondStorySlug}';
      insert into public.comments (user_id, chapter_id, body)
      select '${personaId(7)}', id, 'Pe cealaltă poveste' from public.chapters where code = '${secondStoryCode}';`);
    await page.reload();
    await page.route('**/rest/v1/rpc/my_chapter_comments', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 600));
      await route.continue();
    });
    const picker = page.getByLabel('Story', { exact: true });
    await picker.focus();
    await picker.selectOption({ label: 'Altă poveste' });
    await expect(picker).toBeFocused();
    await expect(comments).toHaveCount(1);
    await expect(comments.first()).toContainText('Pe cealaltă poveste');
    await expect(picker).toBeFocused();
    await page.context().close();
  });
});
