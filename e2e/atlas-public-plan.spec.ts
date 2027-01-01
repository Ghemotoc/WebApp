/**
 * What readers see of a story's plan, in a real browser (stories S1-E17-32 to S1-E17-35 and the
 * epic check S1-E17-QA; bundle ATLAS, part i).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - nothing is public until the writer turns an area on in "What readers see"; an area
 *   turned on shows on the story page and on its own reader page, and turning it off takes it
 *   away at once (S1-E17-32);
 * - "Keep private" on a character keeps it from readers, and only the parts of a sheet the
 *   writer opens show (S1-E17-32, S1-E17-33);
 * - "Preview as a reader" marks an event that waits for a chapter, a visitor doesn't see it,
 *   and a reader who reached that chapter does (S1-E17-35);
 * - a reader can report a public character (S1-E17-34);
 * - the story page puts "From the Story Atlas" on the left and the writer's box, with the labels
 *   under it, on the right at 1440 px, and stacks them in that order at 390 px (S1-E20-13);
 * - a title and a name of one very long word stay inside a phone screen (break test);
 * - every page opens with "The story's world" and "<story> by <writer>, shared by the writer",
 *   with the story's cover in the side card (NEWLOOK-8b), and each
 *   world entry has its own page with "More from the world" under it (GAPS-4, board E36);
 * - the reader pages pass axe, don't scroll sideways and draw no doodle at 390, 768
 *   and 1440 px, light and night, Romanian and English.
 * Test data: adult_writer gets one story of its own with two published chapters, two
 * characters and two events (all deleted at the end); teen_17 is the signed-in reader.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000002';
const storyId = 'e2e17320-0000-4000-9000-000000000001';
const storySlug = 'atlas-public-seed01';
const anaId = 'e2e17320-0000-4000-8000-000000000001';
const cezarId = 'e2e17320-0000-4000-8000-000000000002';
const millEntryId = 'e2e17320-0000-4000-8000-0000000000e1';
const settingsAddress = `/plan/s/${storySlug}/readers`;
const readerBase = `/s/${storySlug}/atlas`;

/** Removes this spec's story (its chapters, characters and events go with it). */
function cleanUp() {
  runSql(`
    delete from public.reading_positions where story_id = '${storyId}';
    delete from public.story_events where story_id = '${storyId}';
    delete from public.story_bible_entries where story_id = '${storyId}';
    delete from public.story_characters where story_id = '${storyId}';
    delete from public.story_plans where story_id = '${storyId}';
    delete from public.chapters where story_id = '${storyId}';
    delete from public.stories where id = '${storyId}';
    update public.profiles set locale = 'ro' where id in ('${writerId}', '${readerId}');`);
}

/** The writer's published story: two chapters, Ana and Cezar, and two events. */
function seedStory() {
  runSql(`
    insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${storyId}', '${writerId}', '${storySlug}', 'Moara de pe deal', 'O moară veche.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
                                 published_title, published_body, first_published_at, last_published_at)
    values ('${storyId}', '${writerId}', 'e2e32aaa', 1, 'Sosirea', 'Unu.', 'published', 'Sosirea', 'Unu.', now(), now()),
           ('${storyId}', '${writerId}', 'e2e32bbb', 2, 'Focul', 'Doi.', 'published', 'Focul', 'Doi.', now(), now());
    insert into public.story_characters (id, story_id, user_id, name, sheet)
    values ('${anaId}', '${storyId}', '${writerId}', 'Ana', '{"occupation": "Morăriță", "secrets": "Știe de foc"}'),
           ('${cezarId}', '${storyId}', '${writerId}', 'Cezar', '{}');
    insert into public.story_events (story_id, user_id, title, display_date, sort_value, description)
    values ('${storyId}', '${writerId}', 'Plecarea', 'Primăvara', 1, ''),
           ('${storyId}', '${writerId}', 'Incendiul', 'Vara', 2, '');
    insert into public.story_bible_entries (id, story_id, user_id, section_id, title, tags, body)
    select wanted.id::uuid, sections.story_id, sections.user_id, sections.id, wanted.title, wanted.tags::text[],
      wanted.body
    from (values
      ('${millEntryId}', 'world', 'Moara', '{deal}', 'Moara macină noaptea. Aici lucrează [[Ana]].'),
      ('e2e17320-0000-4000-8000-0000000000e2', 'world', 'Scocul', '{}', 'Apa vine pe scoc.'),
      ('e2e17320-0000-4000-8000-0000000000e3', 'magic', 'Făina', '{}', 'Făina nu se termină.')
    ) as wanted (id, preset, title, tags, body)
    join public.story_bible_sections as sections
      on sections.story_id = '${storyId}' and sections.preset::text = wanted.preset;`);
}

/** Opens an address in English, signed in as a persona or as a visitor, at a width. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName | null,
  path: string,
  width = 1440,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width, height: 1000 } });
  if (persona !== null) {
    runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
    await useSessionInBrowser(context, (await signInPersona(persona)).session);
  }
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** The names a visitor sees on the public Characters page. */
async function publicCharacterNames(browser: Browser, persona: SignInPersonaName | null) {
  const page = await openAs(browser, persona, `${readerBase}/characters`);
  // The page's heading is "The story's world"; the story's title leads the line under it.
  await expect(page.getByRole('heading', { level: 1, name: 'The story’s world' })).toBeVisible();
  await expect(page.getByTestId('atlas-public-byline')).toContainText('Moara de pe deal');
  // Each character's card holds its picture (when it has one), its name and one quiet line.
  const names = await page.getByTestId('atlas-public-character-name').allInnerTexts();
  await page.context().close();
  return names.map((name) => name.trim());
}

/** Where a part of the page sits, read from its box on screen. */
async function boxOf(page: Page, name: string, role: 'region' | 'heading') {
  const box = await page.getByRole(role, { name, exact: true }).boundingBox();
  if (box === null) throw new Error(`${name} is not on the screen`);
  return box;
}

/**
 * Checks the story page's two columns (S1-E20-13, board R8-StoryPage): from 1024 px the Story
 * Atlas stands on the left, and the writer's box with the labels under it on the right; on a phone
 * the three stack in that order.
 */
async function expectColumnOrder(page: Page, isWide: boolean) {
  const labels = await boxOf(page, 'Labels from the writer', 'heading');
  const world = await boxOf(page, 'From the Story Atlas', 'region');
  const writer = await boxOf(page, 'The writer', 'region');
  if (isWide) {
    expect(world.x + world.width).toBeLessThanOrEqual(writer.x);
    expect(writer.y + writer.height).toBeLessThanOrEqual(labels.y);
    return;
  }
  expect(world.y + world.height).toBeLessThanOrEqual(writer.y);
  expect(writer.y + writer.height).toBeLessThanOrEqual(labels.y);
}

test.describe('Story Atlas for readers (S1-E17-32 to S1-E17-35)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedStory();
  });
  test.afterAll(cleanUp);

  test('nothing is public until the writer turns an area on', async ({ browser }) => {
    const visitor = await openAs(browser, null, `${readerBase}/characters`);
    await expect(visitor.getByText('Not available.', { exact: false })).toBeVisible();
    await visitor.goto(`/s/${storySlug}`);
    await expect(visitor.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(visitor.getByRole('heading', { name: 'From the Story Atlas' })).toHaveCount(0);
    await visitor.context().close();
  });

  test('the writer turns on Characters and Timeline and they show for readers', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    await expect(page.getByRole('heading', { level: 1, name: 'What readers see' })).toBeVisible();
    const areas = page.getByRole('region', { name: 'Areas readers see' });
    await areas.getByRole('switch', { name: 'Characters' }).click();
    await expect(areas.getByRole('switch', { name: 'Characters' })).toBeChecked();
    await areas.getByRole('switch', { name: 'Timeline' }).click();
    await expect(areas.getByRole('switch', { name: 'Timeline' })).toBeChecked();
    // The switches show the writer's choice before the save answers, so wait for both areas to
    // be stored before a visitor looks (closing the page early could drop the second save).
    await expect
      .poll(() =>
        runSql(`select array_to_string(array(select unnest(public_areas) order by 1), ',')
          from public.story_plans where story_id = '${storyId}'`),
      )
      .toBe('characters,timeline');
    // "On the story page" (board E33) lists the two areas that are on, in the switches' order.
    const storyPageSide = page.getByRole('list', { name: 'Areas on the story page' });
    await expect(storyPageSide.getByRole('listitem')).toHaveText([/^Characters/, /^Timeline/]);
    await page.context().close();

    // The story page links to the two areas, and only those.
    const visitor = await openAs(browser, null, `/s/${storySlug}`);
    const world = visitor.getByRole('region', { name: 'From the Story Atlas' });
    await expect(world.getByRole('link', { name: 'Meet the characters' })).toBeVisible();
    await expect(world.getByRole('link', { name: 'Open the timeline' })).toBeVisible();
    await expect(world.getByRole('link', { name: 'See the world' })).toHaveCount(0);
    // The card of Characters names them, and only the ones this reader may see.
    await expect(world.getByText('Ana and Cezar')).toBeVisible();
    // The Story Atlas on the left, the writer and the labels on the right.
    await expectColumnOrder(visitor, true);
    await visitor.setViewportSize({ width: 390, height: 1000 });
    await expectColumnOrder(visitor, false);
    // An area that is off says so, the same way as a story the reader can't read.
    await visitor.goto(`${readerBase}/world`);
    await expect(visitor.getByText('Not available.', { exact: false })).toBeVisible();
    await visitor.context().close();
    expect(await publicCharacterNames(browser, null)).toEqual(['Ana', 'Cezar']);
  });

  test('“Keep private” and the sheet’s parts decide what a reader sees', async ({ browser }) => {
    // "What readers see" lists every character with its role and what readers see of it;
    // "Change" opens the same controls the sheet has (story 6.14, board E33).
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    const cezar = page.getByTestId('atlas-reader-character').filter({ hasText: 'Cezar' });
    await expect(cezar).toContainText('From the start');
    await cezar.getByRole('button', { name: 'Change what readers see of Cezar' }).click();
    await cezar.getByRole('checkbox', { name: 'Keep private: Cezar' }).check();
    await expect(cezar).toContainText('Kept private');
    // "Preview as a reader" is the page's one main button.
    await expect(page.getByRole('link', { name: 'Preview as a reader' })).toBeVisible();
    await page.context().close();
    expect(await publicCharacterNames(browser, null)).toEqual(['Ana']);

    // Ana's page shows the basics but not "Inside", which is closed by default.
    const visitor = await openAs(browser, null, `${readerBase}/characters/${anaId}`);
    await expect(visitor.getByText('Morăriță')).toBeVisible();
    await expect(visitor.getByText('Știe de foc')).toHaveCount(0);
    // Board E37 (story 6.18): the facts sit under a "Basics" heading, with a way back to the cast.
    await expect(visitor.getByRole('heading', { name: 'Basics' })).toBeVisible();
    await expect(
      visitor.getByRole('article').getByRole('link', { name: 'Back to characters' }),
    ).toBeVisible();
    await expect(visitor.getByRole('heading', { name: 'Inside' })).toHaveCount(0);
    // A private character's own address shows nothing of them.
    await visitor.goto(`${readerBase}/characters/${cezarId}`);
    await expect(visitor.getByRole('heading', { name: 'Cezar' })).toHaveCount(0);
    await visitor.context().close();
  });

  test('an event waits for its chapter: marked in the preview, shown once a reader gets there', async ({
    browser,
  }) => {
    // The writer holds "Incendiul" back until chapter 2, from the timeline.
    const page = await openAs(
      browser,
      'adult_writer',
      `/plan/s/${storySlug}/storyline?view=timeline`,
    );
    // The row's "More" menu opens the edit form (story 6.10, board E29).
    await page.getByRole('button', { name: 'More for Incendiul' }).click();
    await page.getByRole('menuitem', { name: 'Edit' }).click();
    const showFrom = page.getByLabel('Readers see it from');
    await showFrom.selectOption({ label: 'Chapter 2: Focul' });
    await expect(showFrom).toHaveValue('e2e32bbb');
    // The preview shows it with the chapter it waits for.
    await page.goto(`/plan/s/${storySlug}/preview/timeline`);
    const previewed = page.getByTestId('atlas-public-event').filter({ hasText: 'Incendiul' });
    await expect(previewed.getByText('Shows from chapter 2: Focul')).toBeVisible();
    await page.context().close();

    // A visitor sees only "Plecarea".
    const visitor = await openAs(browser, null, `${readerBase}/timeline`);
    await expect(visitor.getByTestId('atlas-public-event')).toHaveCount(1);
    await expect(visitor.getByTestId('atlas-public-event')).toContainText('Plecarea');
    await visitor.context().close();

    // A reader who opened chapter 2 sees both, with no chapter marker.
    runSql(`insert into public.reading_positions (user_id, story_id, chapter_id, percent, device_kind)
      select '${readerId}', story_id, id, 10, 'computer' from public.chapters where code = 'e2e32bbb';`);
    const reader = await openAs(browser, 'teen_17', `${readerBase}/timeline`);
    await expect(reader.getByTestId('atlas-public-event')).toHaveCount(2);
    await expect(reader.getByText('Shows from chapter', { exact: false })).toHaveCount(0);
    await reader.context().close();
  });

  test('a reader can report a public character', async ({ browser }) => {
    const reader = await openAs(browser, 'teen_17', `${readerBase}/characters/${anaId}`);
    await reader.getByRole('button', { name: 'Report Ana', exact: false }).click();
    await expect(reader.getByRole('dialog')).toBeVisible();
    await reader.context().close();
  });

  for (const view of everyView([`${readerBase}/characters`, `${readerBase}/timeline`])) {
    test(`reader pages pass axe at ${view.width} px, ${view.theme}, ${view.language}, ${view.address}`, async ({
      browser,
    }) => {
      const context = await browser.newContext();
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await expect(page.getByTestId('atlas-public-byline')).toContainText('Moara de pe deal');
      await expectNoDoodles(page);
      await context.close();
    });
  }

  test('a very long title and name without spaces stay inside a phone screen', async ({
    browser,
  }) => {
    // Break test (Robert, 10 Nov 2026): the longest name the database takes, with no space to
    // break on, and a title to match.
    const longWord = 'Supercalifragilisticexpialidocious'.repeat(4).slice(0, 118);
    runSql(`
      update public.story_characters set name = '${longWord}' where id = '${anaId}';
      update public.stories set title = '${longWord}' where id = '${storyId}';`);
    for (const [persona, address] of [
      [null, `${readerBase}/characters`],
      [null, `${readerBase}/characters/${anaId}`],
      ['adult_writer', settingsAddress],
      ['adult_writer', `/plan/s/${storySlug}/search?q=${longWord}`],
    ] as const) {
      const page = await openAs(browser, persona, address, 390);
      await expect(page.locator('main')).toContainText(longWord.slice(0, 40));
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth - window.innerWidth,
      );
      // On a failure, name the innermost elements that reach past the screen's right edge.
      const widest = overflow > 0 ? await elementsPastTheEdge(page) : '';
      expect(overflow, `${address} scrolls sideways: ${widest}`).toBeLessThanOrEqual(0);
      await page.context().close();
    }
    // The story and the character get their names back, so the tests after this one read the
    // same story as the tests before it.
    runSql(`
      update public.story_characters set name = 'Ana' where id = '${anaId}';
      update public.stories set title = 'Moara de pe deal' where id = '${storyId}';`);
  });

  test('turning an area off takes it away from readers at once', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    const areas = page.getByRole('region', { name: 'Areas readers see' });
    await areas.getByRole('switch', { name: 'Timeline' }).click();
    await expect(areas.getByRole('switch', { name: 'Timeline' })).not.toBeChecked();
    await page.context().close();
    const visitor = await openAs(browser, null, `${readerBase}/timeline`);
    await expect(visitor.getByText('Not available.', { exact: false })).toBeVisible();
    await visitor.context().close();
  });
  test('the band shows the cover and the writer, and a world entry has its own page', async ({
    browser,
  }) => {
    // The writer turns Story world on.
    const page = await openAs(browser, 'adult_writer', settingsAddress);
    const areas = page.getByRole('region', { name: 'Areas readers see' });
    await areas.getByRole('switch', { name: 'Story world' }).click();
    await expect(areas.getByRole('switch', { name: 'Story world' })).toBeChecked();
    // The preview opens an entry on its own page, with no Report button.
    await page.goto(`/plan/s/${storySlug}/preview/world/${millEntryId}`);
    await expect(page.getByRole('heading', { level: 2, name: 'Moara' })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Report', exact: false })).toHaveCount(0);
    await page.context().close();

    // A visitor's World page: the band, then each section's entries as links.
    const visitor = await openAs(browser, null, `${readerBase}/world`);
    await visitor.emulateMedia({ reducedMotion: 'reduce' });
    await expect(visitor.getByTestId('atlas-public-cover')).toBeVisible();
    await expect(visitor.getByTestId('atlas-public-byline')).toHaveText(
      /^.+ by .+\. What the writer shares/,
    );
    await expect(
      visitor.getByRole('heading', { level: 1, name: 'The story’s world' }),
    ).toBeVisible();
    await expect(visitor.getByTestId('atlas-public-entry-row')).toHaveCount(3);
    await expect(visitor.getByText('Moara macină noaptea.', { exact: false })).toHaveCount(0);

    // One entry's page (board E36): its section, its text with a link to a public character, and
    // the rest of the world under it, the same section's entry first.
    await visitor.getByRole('link', { name: 'Moara', exact: true }).click();
    await expect(visitor).toHaveURL(new RegExp(`/atlas/world/${millEntryId}$`));
    await expect(visitor).toHaveTitle(/^Moara: Moara de pe deal/);
    const entry = visitor.getByTestId('atlas-public-entry');
    await expect(entry.getByRole('heading', { level: 2, name: 'Moara' })).toBeVisible();
    await expect(entry.getByText('World and places')).toBeVisible();
    // Story 6.17: the page reads like the story, so the writer's tags stay on the writer's side.
    await expect(entry.getByText('deal', { exact: true })).toHaveCount(0);
    await expect(entry.getByRole('link', { name: 'Ana' })).toHaveAttribute(
      'href',
      `${readerBase}/characters/${anaId}`,
    );
    const more = visitor.getByRole('complementary', { name: 'More from the world' });
    await expect(more.getByRole('link')).toHaveText([/Scocul/, /Făina/]);
    const results = await new AxeBuilder({ page: visitor })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    expect(results.violations).toEqual([]);
    await expectNoDoodles(visitor);

    // "More from the world" opens the next entry; an entry that isn't there says so plainly.
    await more.getByRole('link', { name: /Scocul/ }).click();
    await expect(visitor.getByRole('heading', { level: 2, name: 'Scocul' })).toBeVisible();
    await visitor.goto(`${readerBase}/world/${cezarId}`);
    await expect(visitor.getByText('This entry isn’t shown here.')).toBeVisible();
    await visitor.context().close();

    // On a phone the band and the entry fit the screen: nothing scrolls sideways.
    const phone = await openAs(browser, null, `${readerBase}/world/${millEntryId}`, 390);
    await expect(phone.getByRole('heading', { level: 2, name: 'Moara' })).toBeVisible();
    const overflow = await phone.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await phone.context().close();
  });
});
