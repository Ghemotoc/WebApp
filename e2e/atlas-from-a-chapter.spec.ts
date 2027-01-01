/**
 * The shared characters and the map, opened from inside a chapter (S1-E21-05).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - Contents in the chapter bar links to each part of the plan the writer shares, and to no other;
 * - a character who shows from chapter 8 stays hidden for a reader in chapter 5, in the list and
 *   on the map, and shows once the reader is in chapter 8;
 * - a signed-in reader and a visitor both get back to the chapter they came from;
 * - in a book of 60 chapters the links and the chapter being read are both in view;
 * - a story that shares nothing has no such links in Contents;
 * - the links stand in one swiping line on a phone and the last one in view is cut, in ten
 *   languages; every link can be swiped into view, and the open panel passes axe;
 * - at night the chapter being read has a fill of its own (S1-E21-11).
 * Test data: adult_writer gets one story of 60 chapters and three characters (deleted at the
 * end); support is the signed-in reader.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storyId = 'e2e21050-0000-4000-9000-000000000001';
const storySlug = 'from-a-chapter-seed05';
const authorName = 'E2E Mill Author';
const atlasBase = `/s/${storySlug}/atlas`;

/** The address of a chapter by its number, 1 to 60. */
const chapterPath = (number: number) => `/s/${storySlug}/fac${String(number).padStart(5, '0')}`;

/** Removes this spec's story and everything that hangs on it. */
function cleanUp() {
  runSql(`
    delete from public.reading_positions where story_id = '${storyId}';
    delete from public.story_character_relationships where story_id = '${storyId}';
    delete from public.story_characters where story_id = '${storyId}';
    delete from public.story_plans where story_id = '${storyId}';
    delete from public.chapters where story_id = '${storyId}';
    delete from public.stories where id = '${storyId}';
    delete from public.classic_authors where name = '${authorName}';`);
}

/** The story: 60 chapters, Ana and Bogdan from the start, Cezar from chapter 8, all shared. */
function seedStory() {
  cleanUp();
  runSql(`
    insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating,
                                first_published_at, last_chapter_published_at)
    values ('${storyId}', '${writerId}', '${storySlug}', 'The Mill on the Hill', 'An old mill.', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
                                 published_title, published_body, first_published_at, last_published_at)
    select '${storyId}', '${writerId}', 'fac' || lpad(number::text, 5, '0'), number, 'Night ' || number, 'x', 'published',
      'Night ' || number, repeat('The wheel turned all night and nobody slept.' || E'\\n\\n', 60), now(), now()
    from generate_series(1, 60) as number;
    insert into public.story_characters (story_id, user_id, name, show_from_chapter_id)
    values ('${storyId}', '${writerId}', 'Ana', null),
           ('${storyId}', '${writerId}', 'Bogdan', null),
           ('${storyId}', '${writerId}', 'Cezar',
             (select id from public.chapters where code = 'fac00008' and story_id = '${storyId}'));
    insert into public.story_character_relationships (story_id, user_id, from_character_id,
                                                      to_character_id, kind, note)
    select ana.story_id, ana.user_id, ana.id, other.id, 'partner_of', ''
    from public.story_characters as ana
    join public.story_characters as other on other.story_id = ana.story_id and other.name <> 'Ana'
    where ana.story_id = '${storyId}' and ana.name = 'Ana';`);
  shareAreas(['characters', 'relationship_map']);
}

/** Sets which parts of the plan readers see. */
function shareAreas(areas: string[]) {
  const list = `array[${areas.map((area) => `'${area}'`).join(', ')}]::text[]`;
  runSql(`insert into public.story_plans (story_id, user_id, public_areas)
    values ('${storyId}', '${writerId}', ${list})
    on conflict (story_id) do update set public_areas = excluded.public_areas;`);
}

/** Opens an address as the reader or as a visitor, in a language and at a width. */
async function openAs(
  browser: Browser,
  who: 'reader' | 'visitor',
  path: string,
  { width = 1440, language = 'en' } = {},
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  if (who === 'reader') {
    runSql(`update public.profiles set locale = '${language}' where handle = 'support';`);
    await useSessionInBrowser(context, (await signInPersona('support')).session);
  }
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto(path);
  return page;
}

/** The links above the chapters, in the open Contents. */
const worldLinks = (page: Page) => page.getByRole('navigation', { name: 'The story’s world' });

/** Opens Contents from the chapter bar. */
async function openContents(page: Page) {
  await page.getByRole('button', { name: 'Contents', exact: true }).click();
  await expect(page.getByRole('heading', { name: 'Contents', exact: true })).toBeVisible();
}

/** Reads down a little and waits until the place is kept, as a real reader does. */
async function readALittle(page: Page, chapter: number) {
  await expect(page.getByRole('heading', { level: 1, name: `Night ${chapter}` })).toBeVisible();
  await page.mouse.move(600, 500);
  await page.mouse.wheel(0, 900);
}

/** The place the database has for the reader: the furthest chapter's number, or ''. */
const reachedChapter = () =>
  runSql(`select coalesce(max(chapters.position)::text, '') from public.reading_positions
    join public.chapters on chapters.id = reading_positions.chapter_id
    where reading_positions.story_id = '${storyId}'`);

/** The names on the public Characters page. */
async function shownNames(page: Page): Promise<string[]> {
  await expect(page.getByTestId('atlas-public-character-name').first()).toBeVisible();
  const names = await page.getByTestId('atlas-public-character-name').allInnerTexts();
  return names.map((name) => name.trim());
}

test.describe('The characters and the map from inside a chapter (S1-E21-05)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    seedStory();
    openReleasedLanguages();
  });
  test.afterAll(() => {
    closeReleasedLanguages();
    cleanUp();
  });

  test('a character from chapter 8 stays hidden in chapter 5 and shows in chapter 8', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'reader', chapterPath(5));
    await readALittle(page, 5);
    await expect.poll(reachedChapter, { timeout: 15_000 }).toBe('5');

    // Step 1: Contents links to the two parts the writer shares, and to no other.
    await openContents(page);
    await expect(worldLinks(page).getByRole('link')).toHaveText(['Characters', 'Relationship map']);
    await worldLinks(page).getByRole('link', { name: 'Characters' }).click();
    await expect(page).toHaveURL(new RegExp(`${atlasBase}/characters$`));
    expect(await shownNames(page)).toEqual(['Ana', 'Bogdan']);

    // Step 2: the map doesn't name him either.
    await page.goto(`${atlasBase}/map`);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.locator('main')).toContainText('Bogdan');
    await expect(page.locator('main')).not.toContainText('Cezar');

    // Step 3: Keep reading goes back to chapter 5.
    await page.getByRole('link', { name: 'Keep reading' }).click();
    await expect(page).toHaveURL(new RegExp(`${chapterPath(5)}$`));

    // Step 4: in chapter 8 the same link shows him.
    await page.goto(chapterPath(8));
    await readALittle(page, 8);
    await expect.poll(reachedChapter, { timeout: 15_000 }).toBe('8');
    await openContents(page);
    await worldLinks(page).getByRole('link', { name: 'Characters' }).click();
    await expect(page.getByText('Cezar').first()).toBeVisible();
    expect(await shownNames(page)).toEqual(['Ana', 'Bogdan', 'Cezar']);
    await page.context().close();
  });

  test('a visitor in a classic gets back to the chapter they came from', async ({ browser }) => {
    // Visitors read whole chapters of classics only, so the story is a classic for this test.
    runSql(`insert into public.classic_authors (name, died_year) values ('${authorName}', 1889);
      update public.stories set classic_author_id =
        (select id from public.classic_authors where name = '${authorName}') where id = '${storyId}';`);
    const page = await openAs(browser, 'visitor', chapterPath(5));
    await readALittle(page, 5);
    await openContents(page);
    await worldLinks(page).getByRole('link', { name: 'Characters' }).click();
    // A visitor has no place in the database, so what waits for a later chapter stays hidden.
    expect(await shownNames(page)).toEqual(['Ana', 'Bogdan']);
    await page.getByRole('link', { name: 'Keep reading' }).click();
    await expect(page).toHaveURL(new RegExp(`${chapterPath(5)}$`));
    await page.context().close();
    runSql(`update public.stories set classic_author_id = null where id = '${storyId}';
      delete from public.classic_authors where name = '${authorName}';`);
  });

  test('a story that shares nothing has no such links in Contents', async ({ browser }) => {
    shareAreas([]);
    const page = await openAs(browser, 'reader', chapterPath(5));
    const answer = page.waitForResponse((response) =>
      response.url().includes('get_public_story_plan'),
    );
    await openContents(page);
    await answer;
    await expect(page.getByRole('link', { name: /Night 6/ }).first()).toBeVisible();
    await expect(worldLinks(page)).toHaveCount(0);
    await page.context().close();
    shareAreas(['characters', 'relationship_map']);
  });

  for (const width of [390, 820, 1440]) {
    test(`the links and the open chapter are in view in a long book at ${width} px`, async ({
      browser,
    }) => {
      shareAreas(['characters', 'relationship_map', 'family_tree', 'bible', 'timeline']);
      const page = await openAs(browser, 'reader', chapterPath(40), { width });
      await openContents(page);
      const panel = page.locator('#chapter-contents-panel');
      await expect(worldLinks(page).getByRole('link')).toHaveCount(5);
      await expect(worldLinks(page).getByRole('link').first()).toBeInViewport({ ratio: 1 });
      await expect(page.getByRole('button', { name: 'Close contents' })).toBeInViewport();
      await expect(panel.locator('[aria-current="page"]')).toBeInViewport({ ratio: 1 });
      // The last chapter is reached by scrolling the list alone.
      await panel.getByRole('link', { name: 'Night 60' }).scrollIntoViewIfNeeded();
      await expect(worldLinks(page).getByRole('link').first()).toBeInViewport({ ratio: 1 });
      await page.context().close();
    });
  }

  for (const width of [320, 360, 375, 390, 412, 430]) {
    test(`the last link in view is cut at the edge at ${width} px`, async ({ browser }) => {
      shareAreas(['characters', 'relationship_map', 'family_tree', 'bible', 'timeline']);
      const page = await openAs(browser, 'reader', chapterPath(5), { width });
      await openContents(page);
      await expect(worldLinks(page).getByRole('link')).toHaveCount(5);
      const boxes = await worldLinks(page)
        .getByRole('link')
        .evaluateAll((all) =>
          all.map((link) => {
            const { left, right } = link.getBoundingClientRect();
            return { left, right };
          }),
        );
      // A reader sees that the line goes on when a link starts on the screen and ends outside it.
      expect(boxes.some(({ left, right }) => left < width - 8 && right > width)).toBe(true);
      await page.context().close();
    });
  }

  for (const width of [390, 1440]) {
    test(`the chapter being read stands out at night at ${width} px`, async ({ browser }) => {
      const page = await openAs(browser, 'reader', chapterPath(5), { width });
      await page.evaluate(() => localStorage.setItem('theme-preference', 'night'));
      await page.reload();
      await openContents(page);
      const row = page.locator('#chapter-contents-panel li', {
        has: page.locator('[aria-current="page"]'),
      });
      await expect(row).toHaveCSS('background-color', 'rgb(35, 35, 39)');
      await page.context().close();
    });
  }

  for (const language of ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) {
    test(`the links fit a small phone and pass axe in ${language}`, async ({ browser }) => {
      shareAreas(['characters', 'relationship_map', 'family_tree', 'bible', 'timeline']);
      const page = await openAs(browser, 'reader', chapterPath(5), { width: 320, language });
      await page.locator('#chapter-contents-button').click();
      const links = page.locator('#chapter-contents-panel nav a');
      await expect(links).toHaveCount(5);
      // One line: every link starts at the same height, and the page itself never moves sideways.
      const tops = await links.evaluateAll((all) =>
        all.map((link) => Math.round(link.getBoundingClientRect().top)),
      );
      expect(new Set(tops).size).toBe(1);
      const pageIsWider = () =>
        page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth);
      expect(await pageIsWider()).toBe(false);
      // Each link can be brought into view whole.
      for (const link of await links.all()) {
        await link.focus();
        await link.scrollIntoViewIfNeeded();
        const box = await link.boundingBox();
        expect(box?.x ?? -1).toBeGreaterThanOrEqual(0);
        expect((box?.x ?? 0) + (box?.width ?? 999)).toBeLessThanOrEqual(320);
      }
      const results = await new AxeBuilder({ page })
        .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
        .analyze();
      expect(results.violations).toEqual([]);
      await page.context().close();
    });
  }
});
