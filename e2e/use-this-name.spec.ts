/**
 * A name from the names' pages becomes a character in the Story Atlas (S1-E21-10).
 *
 * What it proves:
 * - a writer picks a name, chooses the story, and only "Create character" saves anything;
 * - with one story nothing is asked, and with none the name waits while the story is started;
 * - a visitor's link leads to sign up and then to the same page;
 * - the free plan's limit keeps the name and lets the writer choose another story;
 * - "Find a name" in a new character's sheet comes back to that sheet and makes no second one, and a
 *   name the writer gave is never written over;
 * - an empty name is said beside the field;
 * - by day and at night axe finds nothing, and long words fit from 320 px and at 200% zoom.
 * Test data: a few names, two stories of adult_writer and one of blocker, all removed afterwards.
 */
import type { Browser, Page } from '@playwright/test';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { removeCharacterNames, seedCharacterNames } from './support/characterNames';
import { findCutTextProblems } from './support/cutText';
import { runSql } from './support/database';
import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

const writerId = '00000000-0000-4000-8000-000000000001';
const newStoryTitle = 'The Salt Mine Choir E2E';
/** The stories this spec adds for adult_writer, the one edited last first. */
const stories = [
  { slug: 'use-name-river-e2e', title: 'What the river took and never gave back to the village' },
  { slug: 'use-name-letters-e2e', title: 'Letters to a lighthouse keeper' },
] as const;

/** Removes what this spec made. */
function cleanUp() {
  runSql(`
    delete from public.story_characters where story_id in
      (select id from public.stories where slug like 'use-name-%' or title = '${newStoryTitle}');
    delete from public.stories where slug like 'use-name-%' or title = '${newStoryTitle}';`);
}

/** The two stories; the first was edited after every other one. */
function seedStories() {
  cleanUp();
  stories.forEach(({ slug, title }, index) =>
    runSql(`
      insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, updated_at)
      values ('${writerId}', '${slug}', '${title}', 'A story.', 'en',
        (select id from public.categories where slug = 'fiction'), 'all_ages',
        now() + interval '${String(10 - index)} minutes');`),
  );
}

/** Opens an address as a member, in English. */
async function openAs(
  browser: Browser,
  who: SignInPersonaName,
  path: string,
  options: Parameters<Browser['newContext']>[0] & { isLongWords?: boolean } = {},
): Promise<Page> {
  const { isLongWords = false, ...contextOptions } = options;
  runSql(`update public.profiles set locale = 'en' where handle = '${who}';`);
  const context = await browser.newContext({ reducedMotion: 'reduce', ...contextOptions });
  await useSessionInBrowser(context, (await signInPersona(who)).session);
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    isLongWords ? PSEUDO_LOCALE_STORAGE_KEY : LANGUAGE_STORAGE_KEY,
    isLongWords ? 'on' : 'en',
  ] as const);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** The names of a story's characters, as the database has them. */
const charactersOf = (slug: string) =>
  runSql(`select coalesce(string_agg(story_characters.name, ',' order by story_characters.name), '')
    from public.story_characters join public.stories on stories.id = story_characters.story_id
    where stories.slug = '${slug}'`);

const createButton = (page: Page) => page.getByRole('button', { name: 'Create character' });
const nameField = (page: Page) => page.getByLabel('Name', { exact: true });

/** The room between the name field and its box, left and right, in pixels. */
const nameFieldSides = (page: Page) =>
  page.getByRole('main').evaluate((main) => {
    const field = main.querySelector('#new-character-name')?.getBoundingClientRect();
    const box = main.querySelector('form')?.parentElement?.getBoundingClientRect();
    if (!field || !box) throw new Error('The form is not on the page');
    return { left: field.left - box.left, right: box.right - field.right };
  });

test.describe('use this name', () => {
  test.use({ locale: 'en-GB' });
  test.beforeAll(() => {
    seedCharacterNames();
    seedStories();
  });
  test.afterAll(() => {
    cleanUp();
    removeCharacterNames();
  });

  test('a writer picks a name, chooses the story, and nothing is saved before', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/character-names/swedish/y');
    await page.getByRole('link', { name: 'Use Ylva' }).click();
    await expect(page).toHaveURL(/\/plan\/new-character\?name=Ylva$/);
    await expect(nameField(page)).toHaveValue('Ylva');
    // The story edited last is chosen, and the page itself has saved nothing.
    await expect(page.getByRole('radio', { name: stories[0].title })).toBeChecked();
    expect(charactersOf(stories[0].slug)).toBe('');
    await page.getByRole('radio', { name: stories[1].title }).check();
    await createButton(page).click();
    await expect(page).toHaveURL(new RegExp(`/plan/s/${stories[1].slug}/characters/[0-9a-f-]+$`));
    await expect(page.locator('#atlas-character-name')).toHaveValue('Ylva');
    expect(charactersOf(stories[1].slug)).toBe('Ylva');
    expect(charactersOf(stories[0].slug)).toBe('');
    await page.context().close();
  });

  test('an empty name is said beside the field, which takes the focus', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/plan/new-character?name=Ylva');
    await nameField(page).fill(' ');
    await createButton(page).click();
    await expect(page.getByText('Give the character a name.')).toBeVisible();
    await expect(nameField(page)).toBeFocused();
    await page.context().close();
  });

  test('the free plan’s limit keeps the name and the other stories', async ({ browser }) => {
    runSql(`
      insert into public.story_characters (story_id, user_id, name)
      select stories.id, stories.user_id, 'Somebody ' || number
      from public.stories, generate_series(1, public.free_limit('characters')) as number
      where stories.slug = '${stories[0].slug}';
      update public.settings set value = 'false' where key = 'premium_open_to_all';`);
    try {
      const page = await openAs(browser, 'adult_writer', '/plan/new-character?name=Ylva');
      await createButton(page).click();
      await expect(page.getByText(/Free keeps \d+ characters per story/)).toBeVisible();
      await expect(nameField(page)).toHaveValue('Ylva');
      await page.getByRole('radio', { name: stories[1].title }).check();
      await expect(page.getByText(/Free keeps \d+ characters per story/)).toBeHidden();
      await createButton(page).click();
      await expect(page).toHaveURL(new RegExp(`/plan/s/${stories[1].slug}/characters/`));
      await page.context().close();
    } finally {
      runSql(`update public.settings set value = 'true' where key = 'premium_open_to_all';`);
    }
  });

  test('a writer without a story starts one, and the name waits', async ({ browser }) => {
    const page = await openAs(browser, 'blocker', '/plan/new-character?name=Ylva');
    await expect(
      page.getByText('A character needs a story first.', { exact: false }),
    ).toBeVisible();
    await expect(createButton(page)).toBeHidden();
    // What the writer typed over the name travels along too.
    await nameField(page).fill('Ylva Öst');
    await page.getByRole('main').getByRole('link', { name: 'Start a story' }).click();
    await startNewStory(page, { title: newStoryTitle });
    await goToLastNewStoryStep(page);
    await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
    await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    // One story: its title stands as a line, with no question.
    await expect(page).toHaveURL(/\/plan\/new-character\?name=/);
    await expect(nameField(page)).toHaveValue('Ylva Öst');
    await expect(page.getByText(newStoryTitle)).toBeVisible();
    await expect(page.getByRole('radio')).toHaveCount(0);
    await createButton(page).click();
    await expect(page.locator('#atlas-character-name')).toHaveValue('Ylva Öst');
    await page.context().close();
  });

  test('a visitor signs up first and then finds the name', async ({ page }) => {
    const next = encodeURIComponent('/plan/new-character?name=Ylva');
    await page.goto('/character-names/swedish/y');
    const link = page.getByRole('link', { name: 'Use Ylva' });
    await expect(link).toHaveAttribute('href', `/sign-up?next=${next}`);
    await expect(link).toHaveAttribute('rel', 'nofollow');
    // Somebody who opens the page itself logs in and comes back to it.
    await page.goto('/plan/new-character?name=Ylva');
    await expect(page).toHaveURL(new RegExp(`/sign-in\\?next=${next.replaceAll('?', '\\?')}$`));
  });

  test('"Find a name" comes back to the same sheet', async ({ browser }) => {
    const { slug } = stories[0];
    runSql(`delete from public.story_characters where story_id =
      (select id from public.stories where slug = '${slug}');`);
    const page = await openAs(browser, 'adult_writer', `/plan/s/${slug}/characters`);
    await page.getByRole('button', { name: 'New character' }).click();
    const sheetName = page.locator('#atlas-character-name');
    await expect(sheetName).toHaveValue('New character');
    const sheetAddress = page.url();
    await page.getByRole('link', { name: 'Find a name' }).click();
    await page.getByRole('region', { name: 'Who’s this?' }).waitFor();
    await page.getByRole('link', { name: /^Use this name: / }).click();
    // Step 1: the same sheet, the name in its field, and nothing saved yet.
    await expect(page).toHaveURL(sheetAddress);
    await expect(sheetName).toBeFocused();
    const picked = await sheetName.inputValue();
    expect(picked).not.toBe('New character');
    expect(charactersOf(slug)).toBe('New character');
    // Step 2: leaving the field saves it, in the one character there is.
    await sheetName.press('Tab');
    await expect.poll(() => charactersOf(slug)).toBe(picked);
    await expect(page.getByRole('link', { name: 'Find a name' })).toBeHidden();
    // Step 3: another name then starts a new character, and a reload changes nothing.
    await page.reload();
    await expect(sheetName).toHaveValue(picked);
    await page.goto('/plan/new-character?name=Ylva');
    await expect(createButton(page)).toBeVisible();
    await page.context().close();
  });

  for (const theme of ['light', 'night'] as const) {
    test(`everybody can use the page, ${theme}`, async ({ browser }) => {
      for (const width of [390, 1440]) {
        const page = await openAs(browser, 'adult_writer', '/');
        const address = '/plan/new-character?name=Ylva';
        await checkScreen(page, { address, width, theme, language: 'en' });
        await expect(createButton(page)).toBeVisible();
        await page.context().close();
      }
    });
  }

  for (const [width, height, zoom] of [
    [320, 800, 1],
    [640, 400, 2],
  ] as const) {
    test(`long words fit at ${String(width)} px, zoom ${String(zoom)}`, async ({ browser }) => {
      const page = await openAs(browser, 'adult_writer', '/plan/new-character?name=Ylva', {
        viewport: { width, height },
        deviceScaleFactor: zoom,
        isLongWords: true,
      });
      await expect(page.getByRole('radio').first()).toBeVisible();
      const spill = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth,
      );
      expect(spill, await elementsPastTheEdge(page)).toBeLessThanOrEqual(0);
      expect([...(await findOverlaps(page)), ...(await findCutTextProblems(page))]).toEqual([]);
      // The field has the same room at both sides of its box (DESIGN, 1 January 2027).
      const sides = await nameFieldSides(page);
      expect(Math.abs(sides.left - sides.right)).toBeLessThanOrEqual(1);
      await page.context().close();
    });
  }
});
