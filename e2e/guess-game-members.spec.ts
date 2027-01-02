/**
 * A writer puts paragraphs of a story into "Guess the title", and a visitor meets one on the home page
 * (story S1-E11-114; boards D24 and D24b).
 *
 * Who runs it: `npm run test:e2e`, and CI (Supabase started first).
 * What it proves:
 * - while the switch is off, Story settings has no such row and the page has nothing to pick;
 * - the writer picks paragraphs with the keyboard, sees one as in the game, says yes, and stops again;
 * - the first paragraph of the home page is a classic's; after "Another one" a member's can come, with
 *   Report, and the report window doesn't give the title away;
 * - axe finds nothing serious, nothing overlaps or scrolls sideways, and the look rules hold.
 * Who may pick and who sees what is proven in supabase/tests/database/777.
 * Test data: a story by adult_writer made in SQL, removed after.
 */
import type { Page } from '@playwright/test';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { openAs } from './support/firstReaders';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storySlug = 'under-the-lift-e2e';
const chapterCode = 'guessg01';
const settingsAddress = `/write/s/${storySlug}/settings`;
const pageAddress = `${settingsAddress}/guess-the-title`;
const paragraphs = [
  'The light in the hall made one long sound, the kind nobody hears until somebody talks about it out loud.',
  'He peeled the first orange in one piece and held it out as if they had known each other for many years.',
  'Somewhere above them a door opened and closed, and for a second they were children who wait on the stairs.',
  'By the third orange she had told him about the exam, the flat and the brother who never called her back.',
];

/** The paragraph the home page starts with: a classic's, as landing_passage() answers it. */
const classicAnswer = {
  passage: 'The sea was quiet that morning, and nobody on the pier said a word about the boat.',
  story_slug: 'a-classic-e2e',
  story_title: 'A Classic',
  author: 'Ann Author',
  chapter_code: 'classic1',
  chapter_title: 'One',
  choices: [
    { title: 'A Classic', author: 'Ann Author' },
    { title: 'Another Classic', author: 'Ann Author' },
    { title: 'A Third Classic', author: 'Ann Author' },
  ],
};

/** Turns the choice on or off for everybody. */
function setSwitch(isOn: boolean) {
  runSql(
    `update public.feature_flags set is_enabled = ${String(isOn)} where key = 'guess_game_members';`,
  );
}

/** Takes the story away, turns the switch off and puts the writer's language back. */
function cleanUp() {
  setSwitch(false);
  runSql(`delete from public.chapters where code = '${chapterCode}';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** One public story with one chapter of four paragraphs that fit the game. */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, genre_slugs)
    values ('${writerId}', '${storySlug}', 'Under the Lift', 'x', 'en',
      (select id from public.categories where slug = 'fiction'), 'completed', 'all_ages', now(), now(),
      array['short_stories']);
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
      status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, '${chapterCode}', 1, 'Between floors', 'x', 400, 'published', 'Between floors',
      '${paragraphs.join('\n\n')}', 400, now() from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'en' where id = '${writerId}';`);
  setSwitch(true);
}

/** Says yes to the second paragraph through the database, the way the page does. */
async function sayYes() {
  const { client } = await signInPersona('adult_writer');
  const { data } = await client.rpc('my_guess_game_paragraphs', {
    story_slug: storySlug,
    chapter_code: chapterCode,
  });
  const second = data?.[1];
  if (second === undefined) throw new Error('The story has no paragraph to pick.');
  const { data: answer } = await client.rpc('save_my_guess_game_picks', {
    story_slug: storySlug,
    picks: [{ chapter_code: chapterCode, paragraph_key: second.paragraph_key }],
  });
  expect(answer).toEqual({ outcome: 'ok' });
}

/** The row "Guess the title" in Story settings. */
const gameRow = (page: Page) => page.getByRole('group', { name: 'Guess the title' });

test.describe('members’ paragraphs in Guess the title (S1-E11-114)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedStory);
  test.afterAll(cleanUp);

  test('while the switch is off a writer sees no choice', async ({ browser }) => {
    setSwitch(false);
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    await expect(page.getByText('Who can comment').first()).toBeVisible();
    await expect(gameRow(page)).toHaveCount(0);
    await page.goto(pageAddress);
    await expect(page.getByText('There’s nothing to pick for this story.')).toBeVisible();
  });

  test('a writer picks paragraphs with the keyboard, says yes and stops again', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    await gameRow(page).getByRole('link', { name: 'Pick paragraphs' }).click();
    await expect(page).toHaveURL(pageAddress);

    // Nothing is picked yet, so there is nothing to say yes to.
    const yes = page.getByRole('button', { name: 'Show in the game' });
    await expect(yes).toBeDisabled();
    const boxes = page.getByRole('checkbox');
    await expect(boxes).toHaveCount(4);
    for (const place of [1, 2, 3]) {
      await boxes.nth(place).focus();
      await page.keyboard.press('Space');
    }
    await expect(page.getByText('Three are picked. Clear one to pick another.')).toBeVisible();
    await expect(boxes.nth(0)).toBeDisabled();
    await boxes.nth(3).uncheck();

    // The preview shows the picked ones, one at a time.
    const preview = page.getByRole('region', { name: 'In the game' });
    await expect(preview).toContainText(paragraphs[1] ?? '');
    await preview.getByRole('button', { name: 'Next paragraph' }).click();
    await expect(preview).toContainText(paragraphs[2] ?? '');

    await yes.click();
    await expect(page).toHaveURL(settingsAddress);
    await expect(gameRow(page)).toContainText('2 paragraphs in the game since');

    await gameRow(page).getByRole('button', { name: 'Stop showing' }).click();
    await expect(gameRow(page)).toContainText('Up to three paragraphs can show');
    await expect(gameRow(page)).toBeFocused();
  });

  test('a changed chapter takes its paragraph out, and the row says so', async ({ browser }) => {
    await sayYes();
    runSql(`update public.chapters set published_body = replace(published_body, 'first orange', 'first pear')
      where code = '${chapterCode}';`);
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    await expect(gameRow(page)).toContainText('One left because the chapter changed.');
    await expect(gameRow(page).getByRole('link', { name: 'Pick again' })).toBeVisible();
  });

  test('a visitor meets the paragraph only after Another one, and can report it', async ({
    browser,
  }) => {
    await sayYes();
    // The test database has no classics, so the first paragraph is answered here. A robot's page asks
    // for it in the browser (server/start-data.ts puts it in the page for a person).
    const context = await browser.newContext({ userAgent: 'guess-game-test-bot' });
    const page = await context.newPage();
    await page.route('**/rest/v1/rpc/landing_passage', (route) =>
      route.fulfill({ json: classicAnswer }),
    );
    await page.addInitScript(() => localStorage.setItem('interface-language', 'en'));
    // For the same reason the database finds no wrong titles; two are added to its real answer.
    await page.route('**/rest/v1/rpc/game_passage', async (route) => {
      const response = await route.fetch();
      const answer = (await response.json()) as { choices: object[] } | null;
      const choices = [...(answer?.choices ?? []), ...classicAnswer.choices].slice(0, 3);
      await route.fulfill({ response, json: answer && { ...answer, choices } });
    });
    const asked: string[] = [];
    page.on('request', (request) => {
      const name = /rpc\/(landing_passage|game_passage)/.exec(request.url())?.[1];
      if (name !== undefined) asked.push(name);
    });
    await page.goto('/');
    const another = page.getByRole('button', { name: 'Another one' });
    await expect(another).toBeVisible();
    expect(await page.content()).not.toContain(paragraphs[1]);
    expect(asked).not.toContain('game_passage');

    // About every second turn is a member's; twenty turns without one would be one in a million.
    const members = page.getByText(paragraphs[1] ?? '');
    for (let turn = 0; turn < 20 && !(await members.isVisible()); turn += 1) {
      const answer = page.waitForResponse(/rpc\/game_passage/);
      await another.click();
      await answer;
      await page.waitForTimeout(100);
    }
    await expect(members).toBeVisible();
    await page.getByRole('button', { name: 'Report this paragraph' }).click();
    const dialog = page.getByRole('dialog');
    await expect(dialog).toBeVisible();
    await expect(dialog).not.toContainText('Under the Lift');
    await page.keyboard.press('Escape');

    await page.getByRole('button', { name: 'Guess the title' }).click();
    await page.getByRole('button', { name: /Under the Lift/ }).click();
    await expect(page.getByText('That’s right!')).toBeVisible();
    await page.getByRole('link', { name: 'Read from here: Under the Lift' }).click();
    await expect(page).toHaveURL(`/s/${storySlug}/${chapterCode}`);
    await context.close();
  });

  test('the page looks right and works for everybody in every view', async ({ browser }) => {
    test.setTimeout(180_000);
    await sayYes();
    const isReady = async (page: Page) => {
      await expect(page.getByRole('checkbox')).toHaveCount(4);
    };
    for (const view of everyView([pageAddress])) {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, view, isReady);
      await expectNoOverlaps(page, `${view.width} px, ${view.language}, ${view.theme}`);
      await context.close();
    }
    await expectLookRulesByDayAndNight(browser, 'adult_writer', pageAddress, isReady);
  });
});
