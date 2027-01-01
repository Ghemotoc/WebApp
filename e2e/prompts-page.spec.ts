/**
 * The page of every writing prompt and its stories, /prompts/earlier, in a real browser (S1-E11-107;
 * Robert, 24 Dec 2026, 13:12 UTC).
 *
 * What it proves:
 * - a visitor reads this week's prompt, the campaign and an earlier one, each with its words, its
 *   days and its stories; a prompt without stories invites the first writer and never says "0"; a
 *   prompt that hasn't started isn't there;
 * - "Write from this prompt" takes a visitor to sign-up, which remembers the prompt, and a member to
 *   the new-story screen;
 * - "/prompts/earlier#<ID>" opens the page on that prompt, and "View more" on the Writers' hub leads there;
 * - the page is in the language of its address;
 * - this week's stories stand inside the blue box: beside the prompt from 1280 px and under its
 *   button below that; "See 9 more" opens the rest in a row under the box; a phone has every story
 *   in one row inside the box; without a story the box has one line instead (S1-E11-121);
 * - nothing on it jumps while it loads;
 * - it follows the look rules, has no serious axe issue and fits 390, 768 and 1440 px.
 * Which stories a reader may see is in supabase/tests/database/689-prompts-page.test.sql.
 * Test data: prompts made in SQL and one story of the seed's adult_writer, removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { expectStillWhileLoading } from './support/layoutShift';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const storyTitle = 'The first good thing (e2e page)';

/** The prompts this spec makes, by their short name. */
const names = {
  weekly: 'New in town',
  campaign: 'Oz, retold',
  earlier: 'The kind lie',
  upcoming: 'Not yet',
};

/** Removes the story and the prompts, and brings the loaded prompts back. */
function cleanUp() {
  // One test reads in English as this member; the other specs expect Romanian again.
  runSql(`update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  runSql(`delete from public.stories where title like '%(e2e page)';
    delete from public.writing_prompts where prompt_en like '%(e2e page).';
    update public.writing_prompts set deleted_at = null where deleted_at = '2001-01-02';`);
}

/** Makes four prompts (one not started yet) and one published story from this week's. */
function addPrompts() {
  runSql(`update public.writing_prompts set deleted_at = '2001-01-02' where deleted_at is null;
    insert into public.writing_prompts
      (prompt_en, prompt_ro, other_words, tag_names, prompt_kind, starts_on, ends_on) values
      ('Think of a first day in a new town (e2e page).', 'Prima zi într-un oraș nou (e2e page).',
        '{"sv": "Tänk dig en första dag i en ny stad (e2e page)."}',
        '{"en": "${names.weekly}", "ro": "Nou în oraș", "sv": "Ny i stan"}',
        'weekly', public.romania_today(), null),
      ('Retell a classic (e2e page).', null, '{}', '{"en": "${names.campaign}"}',
        'campaign', public.romania_today() - 3, public.romania_today() + 40),
      ('Somebody tells a small lie (e2e page).', null, '{}', '{"en": "${names.earlier}"}',
        'weekly', public.romania_today() - 7, null),
      ('Next week (e2e page).', null, '{}', '{"en": "${names.upcoming}"}',
        'weekly', public.romania_today() + 7, null);`);
  // The smallest story the lists show: one published chapter.
  runSql(`with made as (
      insert into public.stories (user_id, title, slug, blurb, category_id, language_code, rating,
        first_published_at, writing_prompt_id)
      select profiles.id, '${storyTitle}', 'the-first-good-thing-e2e-page', 'A story.',
        (select id from public.categories where slug = 'fiction'), 'en', 'all_ages', now(),
        (select id from public.writing_prompts where prompt_en like 'Think of a first day%')
      from public.profiles where handle = 'adult_writer' returning id, user_id)
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'promppg1', 1, 'One', 'Text.', 1, 'published', 'One', 'Text.', 1, now()
    from made;`);
}

/** Adds more published stories from this week's prompt, one minute older each. */
function addMoreStories(count: number) {
  runSql(`with made as (
      insert into public.stories (user_id, title, slug, blurb, category_id, language_code, rating,
        first_published_at, writing_prompt_id)
      select first_story.user_id, 'Story number ' || number || ' (e2e page)',
        'story-number-' || number || '-e2e-page', 'A story.', first_story.category_id, 'en',
        'all_ages', now() - number * interval '1 minute', first_story.writing_prompt_id
      from public.stories as first_story, generate_series(2, ${count + 1}) as number
      where first_story.title = '${storyTitle}' returning id, user_id, slug)
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'prombx' || lpad(split_part(slug, '-', 3), 2, '0'), 1, 'One', 'Text.', 1,
      'published', 'One', 'Text.', 1, now()
    from made;`);
}

/** The ID of one of this spec's prompts. */
function promptId(shortName: string): string {
  return runSql(`select id from public.writing_prompts
    where tag_names ->> 'en' = '${shortName}' and prompt_en like '%(e2e page).';`);
}

/** Opens a page as a visitor whose browser reads in one language. */
async function openAsVisitor(browser: Browser, path: string, locale = 'en-US'): Promise<Page> {
  const page = await (await browser.newContext({ locale })).newPage();
  await page.goto(path);
  return page;
}

/** One prompt's section on the page. */
function sectionOf(page: Page, shortName: string) {
  return page.locator('section').filter({
    has: page.getByRole('heading', { name: shortName, exact: true }),
  });
}

test.describe('the page of every writing prompt (S1-E11-107)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    addPrompts();
  });
  test.afterAll(cleanUp);

  test('a visitor reads every started prompt with its stories', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/prompts/earlier');
    await expect(
      page.getByRole('heading', { level: 1, name: 'Stories from prompts' }),
    ).toBeVisible();
    await expect(page).toHaveTitle('Writing prompts and the stories people wrote from them');
    // Step 1: the order: this week, the campaign, then the earlier one; nothing that hasn't started.
    await expect(page.locator('main :is(h2, h3)')).toHaveText([
      names.weekly,
      names.campaign,
      'Earlier prompts',
      names.earlier,
      'Help with writing',
    ]);
    // Step 2: this week's prompt, its last day and its story.
    const weekly = sectionOf(page, names.weekly);
    await expect(weekly.getByText('The prompt of this week')).toBeVisible();
    await expect(weekly.getByText('ends in 6 days')).toBeVisible();
    // The link in the box goes to the earlier ones (S1-E20-02).
    await expect(weekly.getByRole('link', { name: 'Earlier prompts' })).toHaveAttribute(
      'href',
      /#earlier-prompts$/,
    );
    await expect(weekly.getByText('1 story', { exact: true })).toBeVisible();
    await expect(weekly.getByRole('link', { name: /The first good thing/ })).toBeVisible();
    // Step 3: the others have no story, which an invitation says instead of a "0".
    const campaign = sectionOf(page, names.campaign);
    await expect(campaign.getByText(/^Campaign · until /)).toBeVisible();
    await expect(campaign.getByText('The first story from this prompt shows here.')).toBeVisible();
    await expect(sectionOf(page, names.earlier).getByText(/\b0\b/)).toHaveCount(0);
    await page.context().close();
  });

  test('a visitor signs up first and keeps the prompt', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/prompts/earlier');
    await sectionOf(page, names.earlier)
      .getByRole('link', { name: /^Write from this prompt/ })
      .click();
    await expect(page).toHaveURL(
      `/sign-up?next=${encodeURIComponent(`/write/new?prompt=${promptId(names.earlier)}`)}`,
    );
    await page.context().close();
  });

  test('a member writes from an earlier prompt, and comes from the hub’s View more', async ({
    browser,
  }) => {
    runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
    const context = await browser.newContext({ locale: 'en-US' });
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    await page.goto('/hub');
    await page.getByRole('link', { name: /^View more in / }).click();
    await expect(page).toHaveURL(`/prompts/earlier#${promptId(names.weekly)}`);
    await sectionOf(page, names.earlier)
      .getByRole('link', { name: /^Write from this prompt/ })
      .click();
    await expect(page).toHaveURL(`/write/new?prompt=${promptId(names.earlier)}`);
    await expect(page.getByText('Somebody tells a small lie (e2e page).')).toBeVisible();
    await context.close();
  });

  test('a link to a prompt opens the page on it', async ({ browser }) => {
    const page = await openAsVisitor(browser, `/prompts/earlier#${promptId(names.earlier)}`);
    await page.setViewportSize({ width: 390, height: 700 });
    await page.reload();
    await expect(
      page.getByRole('heading', { level: 3, name: names.earlier, exact: true }),
    ).toBeInViewport();
    expect(await page.evaluate(() => window.scrollY)).toBeGreaterThan(0);
    await page.context().close();
  });

  test('the page is in the language of its address, words without a translation in English', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, '/ro/prompts/earlier', 'ro-RO');
    await expect(
      page.getByRole('heading', { level: 1, name: 'Povești pornite de la teme' }),
    ).toBeVisible();
    await expect(page.getByText('Prima zi într-un oraș nou (e2e page).')).toBeVisible();
    await expect(page.getByText('Retell a classic (e2e page).')).toHaveAttribute('lang', 'en');
    await page.context().close();
  });

  for (const width of [390, 1440]) {
    test(`the page stays still while it loads at ${width} px on a slow connection`, async ({
      browser,
    }) => {
      const context = await browser.newContext({ viewport: { width, height: 900 } });
      await expectStillWhileLoading(await context.newPage(), '/prompts/earlier');
      await context.close();
    });
  }

  test('nothing overlaps and the look rules hold, by day and at night', async ({ browser }) => {
    for (const width of [390, 768, 1440]) {
      const page = await openAsVisitor(browser, '/prompts/earlier');
      await page.setViewportSize({ width, height: 900 });
      await expect(sectionOf(page, names.earlier)).toBeVisible();
      await expectNoOverlaps(page, `/prompts/earlier at ${width} px`);
      await page.context().close();
    }
    await expectLookRulesByDayAndNight(
      browser,
      'adult_writer',
      '/prompts/earlier',
      async (page) => {
        await expect(sectionOf(page, names.earlier)).toBeVisible();
      },
    );
  });

  for (const view of everyView(['/prompts/earlier'])) {
    test(`no serious axe issue at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }

  test('with one story the box shows it, and there is nothing to open', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/prompts/earlier');
    const weekly = sectionOf(page, names.weekly);
    await expect(weekly.getByText('1 story', { exact: true })).toBeVisible();
    await expect(weekly.getByRole('button')).toHaveCount(0);
    await page.context().close();
  });

  test('with twelve stories the box shows three and opens the other nine under it', async ({
    browser,
  }) => {
    addMoreStories(11);
    const page = await openAsVisitor(browser, '/prompts/earlier');
    await page.setViewportSize({ width: 1440, height: 900 });
    const weekly = sectionOf(page, names.weekly);
    const covers = weekly.getByRole('link', { name: /\(e2e page\)/ });
    // Step 1: closed, the newest three covers stand to the right of the prompt.
    await expect(weekly.getByText('12 stories', { exact: true })).toBeVisible();
    await expect(covers.filter({ visible: true })).toHaveCount(3);
    const words = await weekly.getByText('Think of a first day').boundingBox();
    const firstCover = await covers.first().boundingBox();
    expect(firstCover?.x).toBeGreaterThan((words?.x ?? 0) + (words?.width ?? 0));
    // Step 2: open by keyboard; the focus stays on the button and no cover shows twice.
    const seeMore = weekly.getByRole('button', { name: 'See 9 more' });
    await expect(seeMore).toHaveAttribute('aria-expanded', 'false');
    await seeMore.focus();
    await page.keyboard.press('Enter');
    const showFewer = weekly.getByRole('button', { name: 'Show fewer' });
    await expect(showFewer).toBeFocused();
    await expect(showFewer).toHaveAttribute('aria-expanded', 'true');
    await expect(weekly.getByText('9 more stories')).toBeVisible();
    const openRow = weekly.getByRole('region');
    await expect(openRow.getByRole('link')).toHaveCount(9);
    await expect(openRow.getByRole('link').first()).toHaveAccessibleName(/Story number 4 /);
    // Step 3: the arrows move the row, and the button closes it again.
    await weekly.getByRole('button', { name: `Next in ${names.weekly}` }).click();
    await expect.poll(() => openRow.evaluate((row) => row.scrollLeft)).toBeGreaterThan(0);
    await expectNoOverlaps(page, '/prompts/earlier with the row open');
    await showFewer.click();
    await expect(openRow).toBeHidden();
    await expect(seeMore).toBeFocused();
    await page.context().close();
  });

  test('on a tablet the covers stand under the button, on a phone every story swipes in the box', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, '/prompts/earlier');
    const weekly = sectionOf(page, names.weekly);
    const covers = weekly.getByRole('link', { name: /\(e2e page\)/ });
    // Step 1: a tablet: three covers below the main button, and the same way to the others.
    await page.setViewportSize({ width: 768, height: 1024 });
    await expect(covers.filter({ visible: true })).toHaveCount(3);
    const write = await weekly.getByRole('link', { name: /^Write from this prompt/ }).boundingBox();
    expect((await covers.first().boundingBox())?.y).toBeGreaterThan(write?.y ?? Infinity);
    await expect(weekly.getByRole('button', { name: 'See 9 more' })).toBeVisible();
    await expectNoOverlaps(page, '/prompts/earlier with twelve stories at 768 px');
    // Step 2: a phone: all twelve in one row that scrolls, no button, and the page itself doesn't.
    await page.setViewportSize({ width: 390, height: 844 });
    await expect(covers.filter({ visible: true })).toHaveCount(12);
    await expect(weekly.getByRole('button')).toHaveCount(0);
    const row = weekly.getByRole('list', { name: names.weekly });
    expect(await row.evaluate((list) => list.scrollWidth > list.clientWidth)).toBe(true);
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth),
    ).toBe(true);
    await expectNoOverlaps(page, '/prompts/earlier with twelve stories at 390 px');
    await page.context().close();
  });

  test('without a story the box has the prompt, the button and one line', async ({ browser }) => {
    runSql(`delete from public.stories where title like '%(e2e page)';`);
    const page = await openAsVisitor(browser, '/prompts/earlier');
    const weekly = sectionOf(page, names.weekly);
    await expect(weekly.getByText('The first story from this prompt shows here.')).toBeVisible();
    await expect(weekly.getByRole('list')).toHaveCount(0);
    await expect(weekly.getByText(/\b0\b/)).toHaveCount(0);
    await page.context().close();
  });
});
