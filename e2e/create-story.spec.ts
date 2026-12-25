/**
 * Creating a story in a real browser (story S1-E3-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - adult_writer goes through the five steps (NEWLOOK-7a, boards D16 and D02: Next asks for a
 *   category, then for a blurb) and creates a story with
 *   tags "Fantezie" and "fantezie": one tag, shown as "Fantasy" in the English interface (CMS-1e),
 *   set in Romania (its own field, not a tag), the genre Cozy mystery picked by typing (S1-E3-01;
 *   the 18+ genres are offered to adults only), a drawn cover
 *   with a long title at phone width, recoloured within the palette, and sees it on Your writing;
 * - Next refuses to leave the basics without a title or a blurb;
 * - the upload tab is not offered while picture_uploads is off (no uploads in the demo);
 * - teen_17 (read-only while the test is adults only) can't create a story, never sees
 *   adult_writer's new story and is never offered an 18+ genre (rule 18);
 * - the Write button leads to /write, and a signed-out visitor is sent to log in and comes back
 *   to /write/new afterwards (JOIN-FIX);
 * - /write and /write/new pass axe, don't scroll sideways and draw no doodle at 390,
 *   768 and 1440 px, in light and night mode, in Romanian and English.
 * Test data: the seed personas; the story this test makes is deleted at the end.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import {
  goToLastNewStoryStep,
  goToNewStoryStep,
  openNewStoryStep,
  startNewStory,
} from './support/newStoryWizard';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** A title long enough to need the smallest cover size (over 40 characters). */
const longTitle = 'Fata care repara radiouri și alte povești din atelierul bunicului';

/** The two personas' user IDs (supabase/seed.sql). Used only in SQL, never on screen. */
const personaIds: Partial<Record<SignInPersonaName, string>> = {
  adult_writer: '00000000-0000-4000-8000-000000000001',
  teen_17: '00000000-0000-4000-8000-000000000002',
};

/** Removes the stories this test made and puts the personas' language back to the seed's. */
function cleanUp() {
  runSql(`delete from public.stories where title like 'Fata care repara radiouri%';`);
  runSql(
    `update public.profiles set locale = 'ro' where id in ('${personaIds.adult_writer}', '${personaIds.teen_17}');`,
  );
}

/** Opens a page in English as a persona, in a fresh browser context. */
async function openAsPersona(browser: Browser, persona: SignInPersonaName, path: string) {
  // The account's own language wins on every device (S1-E1-04), so it is set to English too.
  runSql(`update public.profiles set locale = 'en' where id = '${personaIds[persona] ?? ''}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('create a story (S1-E3-01)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(cleanUp);

  test('adult_writer creates a story with a drawn cover at phone width', async ({ browser }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write');
    await page.setViewportSize({ width: 390, height: 900 });

    // The Write button is the current page; "New story" opens the form.
    await expect(page.getByRole('link', { name: 'Write', exact: true })).toHaveAttribute(
      'aria-current',
      'page',
    );
    await page.getByRole('link', { name: 'New story', exact: true }).click();
    await expect(page.getByRole('heading', { name: 'Start a new story' })).toBeVisible();

    // No upload tab while picture_uploads is off (decided 23 Oct 2026).
    await expect(page.getByText('Upload a picture')).toHaveCount(0);

    // Step 1 (board D16): nothing is picked at first, and Next says to pick a category
    // (FORMS-1, Robert, 27 Nov 2026).
    await expect(openNewStoryStep(page)).toHaveText('Category and language');
    const cards = page.getByRole('radiogroup', { name: 'What are you writing?' });
    await expect(cards.getByRole('radio', { checked: true })).toHaveCount(0);
    await page.getByRole('button', { name: 'Next', exact: true }).click();
    await expect(page.getByText('Pick one to go on.')).toBeVisible();
    await expect(openNewStoryStep(page)).toHaveText('Category and language');
    // Step 2 (board D02): the step row says what step 1 holds; the blurb is required.
    await startNewStory(page, {
      title: longTitle,
      blurb: '',
      category: 'Fiction',
      language: 'Romanian (ro)',
    });
    await expect(page.getByText('Step 1 · Fiction, Romanian')).toBeVisible();
    await page.getByRole('button', { name: 'Next', exact: true }).click();
    await expect(page.getByText('Write a one or two sentence blurb to go on.')).toBeVisible();
    await expect(openNewStoryStep(page)).toHaveText('The basics');
    await page.getByLabel('Blurb').fill('O vară în atelierul bunicului din Ploiești.');

    // "Set in" (board D02): Romania is a country chip, not a tag.
    const setInField = page.getByRole('combobox', { name: 'Set in' });
    await setInField.fill('Romania');
    await setInField.press('Enter');
    await expect(page.getByRole('button', { name: 'Remove Romania' })).toBeVisible();

    // Genres (S1-E3-01): the empty field offers the 14 most common genres (GENRES, Robert,
    // 29 Nov 2026); typing a few letters searches every genre, and picking one adds it as a chip.
    // An adult is offered the 18+ genres too.
    const genreField = page.getByRole('combobox', { name: 'Genres' });
    const genreListId = await genreField.getAttribute('list');
    await expect(page.locator(`[id="${String(genreListId)}"] option`)).toHaveCount(14);
    await genreField.fill('Ero');
    await expect(page.locator('datalist option[value="Erotica"]')).toHaveCount(1);
    await genreField.fill('Cozy');
    await expect(page.locator('datalist option[value="Cozy mystery"]')).toHaveCount(1);
    await genreField.fill('Cozy mystery');
    await expect(page.getByRole('button', { name: 'Remove Cozy mystery' })).toBeVisible();
    await expect(page.getByText('1 of 3 genres.', { exact: false })).toBeVisible();

    // Tags: Fantezie and fantezie are one tag, the recommended Fantasy, named in the interface
    // language (CMS-1e); the counter says so.
    const tagField = page.getByPlaceholder('Add a tag');
    await tagField.fill('Fantezie');
    await tagField.press('Enter');
    await tagField.fill('fantezie');
    await tagField.press('Enter');
    await expect(
      page.getByRole('button', { name: 'Remove tag Fantasy', exact: true }),
    ).toBeVisible();
    await expect(
      page.getByRole('button', { name: 'Remove tag Fantezie', exact: true }),
    ).toHaveCount(0);
    await expect(page.getByText('1 of 10 tags,', { exact: false })).toBeVisible();

    // Step 3: the cover.
    await goToNewStoryStep(page, 'Cover');

    // A drawn cover: Starry night, recoloured to a Sky background; the preview carries the
    // full long title with no clipping, and the pen name.
    await page.getByRole('radio', { name: 'Starry night' }).click();
    await page.getByRole('radio', { name: 'Background: Sky' }).click();
    const preview = page.getByRole('img', { name: /Cover preview: Starry night, Sky background/ });
    await expect(preview).toBeVisible();
    await expect(preview.getByText(longTitle)).toBeVisible();
    await expect(preview.getByText('Lia Scrie')).toBeVisible();
    const previewTitle = preview.getByText(longTitle);
    const isClipped = await previewTitle.evaluate(
      (element) => element.scrollWidth > element.clientWidth + 1,
    );
    expect(isClipped).toBe(false);
    await expect(page.getByRole('button', { name: 'Use the automatic cover' })).toBeVisible();

    // Nothing scrolls sideways on the phone.
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      390,
    );

    // Step 4 starts public, so Next moves straight on; step 5 holds the labels.
    await goToNewStoryStep(page, 'Labels, rating and AI');
    // Every story needs a rating and an AI answer before it saves (S1-E3-06).
    await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
    await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    // Create: the story appears on Your writing, only to its writer until published.
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    // Chapter one is made with the story and the editor opens on it (S1-E3-02a).
    await expect(page).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);
    await expect(page.getByRole('textbox', { name: 'Chapter text' })).toBeVisible();
    await page.goto('/write');
    const card = page.getByRole('article', { name: longTitle });
    await expect(card).toBeVisible();
    // Board D01: a story with nothing out says only that, "Only you · nothing published yet";
    // the category, tags and rating live on the story page and in settings, and the database
    // checks below cover them.
    await expect(card.getByText('Only you', { exact: true })).toBeVisible();
    await expect(card.getByText('nothing published yet', { exact: true })).toBeVisible();

    // In the database: owned by adult_writer's user ID, with the chosen cover, one tag and
    // Romania in "Set in".
    expect(
      runSql(
        `select user_id || ' ' || cover_kind || ' ' || cover_design || ' ' || cover_background
         from public.stories where title = '${longTitle}'`,
      ),
    ).toBe('00000000-0000-4000-8000-000000000001 drawn starry sky');
    expect(
      runSql(
        `select count(*) from public.story_tags where story_id = (select id from public.stories where title = '${longTitle}')`,
      ),
    ).toBe('1');
    expect(
      runSql(
        `select array_to_string(set_in_countries, ',') from public.stories where title = '${longTitle}'`,
      ),
    ).toBe('RO');
    expect(
      runSql(
        `select array_to_string(genre_slugs, ',') from public.stories where title = '${longTitle}'`,
      ),
    ).toBe('cosy_mystery');
  });

  test('teen_17 cannot create a story and does not see adult_writer’s new story', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'teen_17', '/write');
    await expect(page.getByText(longTitle)).toHaveCount(0);
    // The seed gives teen_17 one draft story, so the list is not empty.
    await expect(page.getByRole('article', { name: 'Scrisori din cutia poștală' })).toBeVisible();

    await page.goto('/write/new');
    // The genre list has loaded, and holds no 18+ genre for a 17-year-old (genres_select_public).
    await startNewStory(page, { title: 'Fata care repara radiouri (teen)' });
    // Typing searches every genre the teen may use (the empty field offers only the 14 most common).
    const teenGenreField = page.getByRole('combobox', { name: 'Genres' });
    await teenGenreField.fill('Cozy');
    await expect(page.locator('datalist option[value="Cozy mystery"]')).toHaveCount(1);
    await teenGenreField.fill('Ero');
    await expect(page.locator('datalist option[value="Erotica"]')).toHaveCount(0);
    await teenGenreField.fill('');
    await goToLastNewStoryStep(page);
    // Every story needs a rating and an AI answer before it saves (S1-E3-06).
    await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
    await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Create and write chapter one' }).click();
    await expect(
      page.getByText('Confirm the email and choose a username to start a story.', { exact: false }),
    ).toBeVisible();
    expect(runSql(`select count(*) from public.stories where title like '%(teen)'`)).toBe('0');
  });

  test('the form refuses an empty title before asking the database', async ({ browser }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write/new');
    // The basics won't move on without a title (board D02).
    await startNewStory(page, { title: '' });
    await page.getByRole('button', { name: 'Next', exact: true }).click();
    await expect(page.getByText('Give the story a title.')).toBeVisible();
    await expect(openNewStoryStep(page)).toHaveText('The basics');
    await expect(page.getByRole('textbox', { name: 'Title' })).toHaveAttribute(
      'aria-invalid',
      'true',
    );
  });

  test('a signed-out visitor is sent to log in and comes back to /write/new', async ({
    browser,
  }) => {
    // JOIN-FIX (Robert, 12 Dec 2026): /write/new used to show only a line asking to log in.
    const context = await browser.newContext();
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    const page = await context.newPage();
    await page.goto('/write/new');
    await expect(page).toHaveURL(/\/sign-in\?next=%2Fwrite%2Fnew$/);
    // Logging in by email brings the writer back to the new story page.
    await page.getByLabel('Email', { exact: true }).fill('adult_writer@personas.test');
    await page.getByLabel('Password', { exact: true }).fill('Persona-Test-2026!');
    await page.getByRole('button', { name: 'Log in', exact: true }).click();
    await expect(page).toHaveURL(/\/write\/new$/);
    await context.close();
  });

  test.describe('every view is accessible, fits the width and draws no doodle', () => {
    for (const view of everyView(['/write', '/write/new'])) {
      test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
        page,
      }) => {
        // The account's own language wins over the device's (S1-E1-04), so it is set to the view's
        // language first; otherwise the check races the profile load.
        runSql(
          `update public.profiles set locale = '${view.language}' where id = '${personaIds.adult_writer ?? ''}';`,
        );
        await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
        await checkScreen(page, view);
        await expectNoDoodles(page);
      });
    }
  });
});
