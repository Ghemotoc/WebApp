/**
 * The page of every writing prompt and its stories, /prompts, in a real browser (S1-E11-107;
 * Robert, 24 Dec 2026, 13:12 UTC).
 *
 * What it proves:
 * - a visitor reads this week's prompt, the campaign and an earlier one, each with its words, its
 *   days and its stories; a prompt without stories invites the first writer and never says "0"; a
 *   prompt that hasn't started isn't there;
 * - "Write from this prompt" takes a visitor to sign-up, which remembers the prompt, and a member to
 *   the new-story screen;
 * - "/prompts#<ID>" opens the page on that prompt, and "View more" on the Writers' hub leads there;
 * - the page is in the language of its address;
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
  runSql(`delete from public.stories where title = '${storyTitle}';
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
    has: page.getByRole('heading', { level: 2, name: shortName, exact: true }),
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
    const page = await openAsVisitor(browser, '/prompts');
    await expect(
      page.getByRole('heading', { level: 1, name: 'Stories from prompts' }),
    ).toBeVisible();
    await expect(page).toHaveTitle('Writing prompts and the stories people wrote from them');
    // Step 1: the order: this week, the campaign, then the earlier one; nothing that hasn't started.
    await expect(page.locator('main section h2')).toHaveText([
      names.weekly,
      names.campaign,
      names.earlier,
      'Help with writing',
    ]);
    // Step 2: this week's prompt, its last day and its story.
    const weekly = sectionOf(page, names.weekly);
    await expect(weekly.getByText('ends in 6 days')).toBeVisible();
    await expect(weekly.getByText('1 story', { exact: true })).toBeVisible();
    await expect(weekly.getByRole('link', { name: /The first good thing/ })).toBeVisible();
    // Step 3: the others have no story, which an invitation says instead of a "0".
    const campaign = sectionOf(page, names.campaign);
    await expect(campaign.getByText(/^Campaign · until /)).toBeVisible();
    await expect(campaign.getByText('Nobody has written from this one yet.')).toBeVisible();
    await expect(sectionOf(page, names.earlier).getByText(/\b0\b/)).toHaveCount(0);
    await page.context().close();
  });

  test('a visitor signs up first and keeps the prompt', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/prompts');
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
    await expect(page).toHaveURL(`/prompts#${promptId(names.weekly)}`);
    await sectionOf(page, names.earlier)
      .getByRole('link', { name: /^Write from this prompt/ })
      .click();
    await expect(page).toHaveURL(`/write/new?prompt=${promptId(names.earlier)}`);
    await expect(page.getByText('Somebody tells a small lie (e2e page).')).toBeVisible();
    await context.close();
  });

  test('a link to a prompt opens the page on it', async ({ browser }) => {
    const page = await openAsVisitor(browser, `/prompts#${promptId(names.earlier)}`);
    await page.setViewportSize({ width: 390, height: 700 });
    await page.reload();
    await expect(
      page.getByRole('heading', { level: 2, name: names.earlier, exact: true }),
    ).toBeInViewport();
    expect(await page.evaluate(() => window.scrollY)).toBeGreaterThan(0);
    await page.context().close();
  });

  test('the page is in the language of its address, words without a translation in English', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, '/ro/prompts', 'ro-RO');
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
      await expectStillWhileLoading(await context.newPage(), '/prompts');
      await context.close();
    });
  }

  test('nothing overlaps and the look rules hold, by day and at night', async ({ browser }) => {
    for (const width of [390, 768, 1440]) {
      const page = await openAsVisitor(browser, '/prompts');
      await page.setViewportSize({ width, height: 900 });
      await expect(sectionOf(page, names.earlier)).toBeVisible();
      await expectNoOverlaps(page, `/prompts at ${width} px`);
      await page.context().close();
    }
    await expectLookRulesByDayAndNight(browser, 'adult_writer', '/prompts', async (page) => {
      await expect(sectionOf(page, names.earlier)).toBeVisible();
    });
  });

  for (const view of everyView(['/prompts'])) {
    test(`no serious axe issue at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
