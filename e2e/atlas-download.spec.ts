/**
 * End-to-end tests for Download the Atlas (story PREMIUM-3; Robert, 30 Nov 2026; board E43).
 *
 * What it proves:
 * - At a glance has Download; it opens "Download the Atlas" with every part ticked, Pictures and
 *   Private notes on, and no plan notice (V87, Robert, 12 Dec 2026);
 * - pressing Download PDF with no part ticked says "Tick at least one part." and makes nothing;
 * - with Cast ticked it saves "<title> Atlas <date>.pdf" on the device;
 * - for a story in a series, "Whole series" is chosen and the file is named after the series;
 * - the open dialog passes axe at 390, 768 and 1440 px, by day and at night, in Romanian and
 *   English.
 * Persona: adult_writer, with the seed story "Stația meteo" (statia-meteo-seed01).
 */
import { readFileSync } from 'node:fs';

import { type Browser, type Download, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storySlug = 'statia-meteo-seed01';
const glanceAddress = `/plan/s/${storySlug}`;

/** Removes this spec's series and puts the writer back in Romanian. */
function cleanUp() {
  runSql(`
    delete from public.story_series where user_id = '${writerId}' and slug = 'download-e2e';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Opens At a glance in English as the writer, in a fresh browser context. */
async function openGlance(browser: Browser): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(glanceAddress);
  return page;
}

/**
 * Checks a saved file is a PDF. Its name is checked on the "Saved as" line instead: a browser on
 * a machine without a UTF-8 locale names a file with ș or ț just "download".
 */
async function expectPdf(file: Download) {
  const path = await file.path();
  expect(readFileSync(path).subarray(0, 5).toString('latin1')).toBe('%PDF-');
}

/** Presses Download at the top of At a glance and waits for the dialog. */
async function openDialog(page: Page) {
  await page.getByRole('button', { name: /^(Download|Descarcă)$/ }).click();
  return page.getByRole('dialog');
}

test.describe('Download the Atlas (PREMIUM-3)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('the dialog starts with every part, pictures and private notes', async ({ browser }) => {
    const page = await openGlance(browser);
    const dialog = await openDialog(page);
    await expect(dialog.getByRole('heading', { name: 'Download the Atlas' })).toBeVisible();
    for (const part of [
      'Cast',
      'Story world',
      'Ideas',
      'Storyline',
      'Chapter plans',
      'Marketing page',
    ]) {
      await expect(dialog.getByRole('checkbox', { name: part })).toBeChecked();
    }
    await expect(dialog.getByRole('switch', { name: 'Pictures' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    await expect(dialog.getByRole('switch', { name: 'Private notes' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    // V87: the dialog names no plan while premium is open to everyone.
    await expect(dialog.getByText('Free while we test.')).toHaveCount(0);
    await expect(dialog.getByText(/come with Premium/)).toHaveCount(0);
    // A story in no series has no "What" choice.
    await expect(dialog.getByRole('radio')).toHaveCount(0);
    await page.context().close();
  });

  test('no part ticked says what is missing; Cast alone saves the PDF', async ({ browser }) => {
    const page = await openGlance(browser);
    const dialog = await openDialog(page);
    for (const part of [
      'Cast',
      'Story world',
      'Ideas',
      'Storyline',
      'Chapter plans',
      'Marketing page',
    ]) {
      await dialog.getByRole('checkbox', { name: part }).uncheck();
    }
    await dialog.getByRole('button', { name: 'Download PDF' }).click();
    await expect(dialog.getByText('Tick at least one part.')).toBeVisible();
    await dialog.getByRole('checkbox', { name: 'Cast' }).check();
    const saving = page.waitForEvent('download');
    await dialog.getByRole('button', { name: 'Download PDF' }).click();
    const file = await saving;
    await expectPdf(file);
    await expect(
      dialog.getByText(/^Saved as “Stația meteo Atlas .+ 2\d{3}\.pdf”\.$/),
    ).toBeVisible();
    await page.context().close();
  });

  test('a story in a series starts on the whole series, named after it', async ({ browser }) => {
    runSql(`
      insert into public.story_series (user_id, name, slug) values ('${writerId}', 'Cărțile minei', 'download-e2e');
      insert into public.story_series_stories (series_id, story_id, user_id, position)
      select id, '00000000-0000-4000-9000-000000000001', user_id, 1 from public.story_series where slug = 'download-e2e';`);
    const page = await openGlance(browser);
    const dialog = await openDialog(page);
    await expect(dialog.getByRole('radio', { name: 'Whole series' })).toBeChecked();
    await expect(dialog.getByText(/A PDF named “Cărțile minei Atlas /)).toBeVisible();
    const saving = page.waitForEvent('download');
    await dialog.getByRole('button', { name: 'Download PDF' }).click();
    await expectPdf(await saving);
    await expect(dialog.getByText(/^Saved as “Cărțile minei Atlas .+\.pdf”\.$/)).toBeVisible();
    await page.context().close();
    cleanUp();
  });

  everyView([glanceAddress]).forEach((view) => {
    test(`the open dialog passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, view, async (opened) => {
        await (await openDialog(opened)).getByRole('checkbox').first().waitFor();
      });
      await expectNoDoodles(page);
      await context.close();
    });
  });
});
