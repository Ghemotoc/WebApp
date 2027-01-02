/**
 * Story status, settings, deletion and the story page in a real browser (story S1-E3-05).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - adult_writer marks a story Completed and sets "Who can comment" to Nobody in story settings;
 *   the card on Writing shows "Completed" and the Ongoing / Completed filter works;
 * - the story page shows the status and the comments setting (to the owner, as a preview);
 *   teen_17 can't open adult_writer's unpublished story;
 * - deleting asks for the title (board D12), hides the story at once (the page says it isn't
 *   available), lists it under "Recently deleted" and undoes it; the purge job removes it only
 *   after 30 days;
 * - the settings and story pages pass axe, don't scroll sideways and draw no doodle at
 *   390, 768 and 1440 px, in light and night mode, in Romanian and English.
 * Test data: the seed story "Stația meteo" (adult_writer); it is put back as the seed made it.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { openStorySettingsFromWriting } from './support/writingRows';

/** The seed story under test (supabase/seed.sql) and its owner. IDs are used only in SQL. */
const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';
const teenId = '00000000-0000-4000-8000-000000000002';

/** Puts the seed story and the personas' language back as the seed made them. */
function cleanUp() {
  runSql(`update public.stories set completion_status = 'ongoing', comments_enabled = true, deleted_at = null,
    title = 'Stația meteo' where id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id in ('${writerId}', '${teenId}');`);
}

/** Opens a page in English as a persona, in a fresh browser context. */
async function openAsPersona(browser: Browser, persona: SignInPersonaName, path: string) {
  const personaId = persona === 'teen_17' ? teenId : writerId;
  runSql(`update public.profiles set locale = 'en' where id = '${personaId}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

test.describe('story status, settings and deletion (S1-E3-05)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('the writer marks the story Completed, sets who can comment to Nobody, and the card and filter follow', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write');
    const card = page.getByRole('article', { name: 'Stația meteo' });
    // Board D01: Story settings is reached through the story's Chapters page (board D03).
    await openStorySettingsFromWriting(page, 'Stația meteo');
    // Board D07: "Story settings" is the heading; the breadcrumb names the story and leads back to
    // its chapters, and the side menu lists the boxes.
    await expect(page.getByRole('heading', { level: 1, name: 'Story settings' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Stația meteo', exact: true })).toHaveAttribute(
      'href',
      /\/write\/s\/.+\/chapters$/,
    );
    const menu = page.getByRole('navigation', { name: 'Story settings sections' });
    await expect(menu.getByRole('link')).toHaveCount(8);

    // Board D07: Status is a small segmented track; its label lies over the radio, so it is clicked.
    const status = page.getByRole('group', { name: 'Status', exact: true });
    await status.locator('label', { hasText: 'Completed' }).click();
    await expect(status.getByRole('radio', { name: 'Completed' })).toBeChecked();
    // MUST-1a: "Who can comment" is one setting (a drop-down on board D07); Nobody is the old
    // switch turned off.
    const whoCanComment = page.getByRole('combobox', { name: 'Who can comment' });
    await expect(whoCanComment).toHaveValue('everyone');
    await whoCanComment.selectOption('nobody');
    await expect(page.getByText('Hides existing comments and stops new ones.')).toBeVisible();
    await page.getByRole('button', { name: 'Save changes' }).click();
    await expect(page.getByText('Saved.', { exact: true })).toBeVisible();
    expect(
      runSql(
        `select completion_status || ' ' || comments_enabled from public.stories where id = '${storyId}'`,
      ),
    ).toBe('completed false');

    // A finished story shows no status pill (Robert, 6 Nov 2026: "Completed" is a filter, not
    // a tag): board D01 says it as a plain word first in the card's meta line, not in bold like
    // "Ongoing" (user story 5.1); the filter keeps or drops it.
    await page.goto('/write');
    await expect(card).toBeVisible();
    await expect(card.getByRole('listitem').first()).toHaveText('Completed');
    // Board D01: the filter is a row of pressed buttons in the kit's tabs look.
    const filter = page.getByRole('group', { name: 'Show' });
    await filter.getByRole('button', { name: 'Ongoing', exact: true }).click();
    await expect(card).toHaveCount(0);
    await filter.getByRole('button', { name: 'Completed', exact: true }).click();
    await expect(filter.getByRole('button', { name: 'Completed', exact: true })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    await expect(card).toBeVisible();
  });

  test('the story page shows the status and comments setting to its owner; teen_17 can’t open it', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', `/s/${slug}`);
    await expect(page.getByRole('heading', { level: 1, name: 'Stația meteo' })).toBeVisible();
    await expect(
      page.getByText("Other members can't see this until chapter one is out", { exact: false }),
    ).toBeVisible();
    await expect(page.getByText('Lia Scrie').first()).toBeVisible();
    // The owner can't report their own story, so the shared Report button isn't shown to them
    // (S1-E10-01 replaced the e-mail link, architecture 1.7.11).
    await expect(page.getByRole('button', { name: 'Report this story' })).toHaveCount(0);
    // Completed shows once, in the line of facts under the writer (S1-E20-02).
    const facts = page.getByRole('list', { name: 'About this story' });
    await expect(facts.getByText('Completed', { exact: true })).toBeVisible();
    // Comments are off, so the box of facts at the right has that row (S1-E20-13).
    const commentsRow = page.getByText('Comments', { exact: true }).locator('..');
    await expect(commentsRow.getByText('Off', { exact: true })).toBeVisible();

    const teenPage = await openAsPersona(browser, 'teen_17', `/s/${slug}`);
    await expect(
      teenPage.getByRole('heading', { name: 'This story isn’t available' }),
    ).toBeVisible();
  });

  test('deleting asks for the title, hides the story at once, and can be undone; the purge waits 30 days', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/settings`);
    await page.getByRole('button', { name: 'Delete story' }).click();
    // Board D12: the dialog says what goes and asks for the title before it deletes.
    const dialog = page.getByRole('dialog', { name: 'Delete Stația meteo?' });
    await expect(dialog.getByText(/kept 30 days in Recently deleted with Undo/)).toBeVisible();
    // A class and a contest lose the story too (S1-E16-20).
    await expect(dialog.getByText(/Any contest entry goes too/)).toBeVisible();
    // This story has no chapters, so the dialog says nothing else goes with it.
    await expect(dialog.getByText('No chapters yet, so nothing else goes.')).toBeVisible();
    await dialog.getByRole('button', { name: 'Delete the story' }).click();
    await expect(
      dialog.getByText('Type the title exactly as above.', { exact: false }),
    ).toBeVisible();
    await expect(dialog.getByLabel('Type the title to delete it')).toBeFocused();
    await dialog.getByLabel('Type the title to delete it').fill('Stația meteo');
    await dialog.getByRole('button', { name: 'Delete the story' }).click();
    await expect(page.getByText('Story deleted.', { exact: false })).toBeVisible();
    expect(
      runSql(`select deleted_at is not null from public.stories where id = '${storyId}'`),
    ).toBe('t');

    // Hidden at once from readers (the owner's page says so too) and from the live list.
    await page.goto(`/s/${slug}`);
    await expect(page.getByRole('heading', { name: 'This story isn’t available' })).toBeVisible();
    await page.goto('/write');
    await expect(page.getByRole('article', { name: 'Stația meteo' })).toHaveCount(0);
    const deleted = page.getByRole('region', { name: 'Recently deleted' });
    await expect(deleted.getByText('Stația meteo')).toBeVisible();

    // The purge leaves it alone before 30 days; undo brings it back.
    expect(runSql('select public.purge_deleted_stories()')).toBe('0');
    await deleted.getByRole('button', { name: 'Undo' }).click();
    await expect(page.getByRole('article', { name: 'Stația meteo' })).toBeVisible();
    expect(runSql(`select deleted_at is null from public.stories where id = '${storyId}'`)).toBe(
      't',
    );
  });

  test('a signed-out visitor sees "not available" for an unpublished story', async ({ page }) => {
    await page.goto(`/s/${slug}`);
    await expect(
      page.getByRole('heading', { name: /nu este disponibilă|isn’t available/ }),
    ).toBeVisible();
  });

  test.describe('every view is accessible, fits the width and draws no doodle', () => {
    for (const view of everyView([`/write/s/${slug}/settings`, `/s/${slug}`])) {
      test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
        page,
      }) => {
        // The account's own language wins over the device's (S1-E1-04), so it is set to the view's
        // language first; otherwise the check races the profile load.
        runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
        await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
        await checkScreen(page, view);
        await expectNoDoodles(page);
      });
    }
  });
});
