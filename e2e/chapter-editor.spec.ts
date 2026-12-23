/**
 * The chapter editor in a real browser (story S1-E3-02a).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - "Write chapter one" on a story card makes the chapter and opens the editor; typing a title
 *   and text saves on blur ("Saved at …") and the database holds the Markdown with ș and ț;
 * - the toolbar works by keyboard alone: one tab stop, arrows between the formatting buttons,
 *   every one named with its shortcut; Ctrl+B makes bold text, which is stored as **bold**,
 *   also when the space after the word was typed in bold (S1-E3-17);
 * - a typed "<script>" is stored as escaped text and shows as text, never runs;
 * - the autosave saves on its own half a second after typing stops (user story 5.5);
 * - teen_17 can't open adult_writer's chapter; a signed-out visitor is sent to log in, with the
 *   chapter as the page to come back to (JOIN-FIX);
 * - the editor passes axe, fits the width and draws no doodle at 390, 768 and 1440 px,
 *   light and night, ro and en.
 * Test data: the seed story "Stația meteo" (adult_writer); its chapters are deleted after.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { editorSaveStatus } from './support/chapterEditor';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';
const teenId = '00000000-0000-4000-8000-000000000002';

/** Removes the chapters this spec made and puts the personas' language back. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id in ('${writerId}', '${teenId}');`);
}

/** The code of the seed story's first chapter, once it exists. */
function firstChapterCode(): string {
  return runSql(
    `select code from public.chapters where story_id = '${storyId}' order by position limit 1`,
  );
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

test.describe('chapter editor (S1-E3-02a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('"Write chapter one" opens the editor; the title and text save on blur with ș and ț', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write');
    // The page's timers run on a clock the test controls (they keep pace with real time until
    // paused below).
    await page.clock.install();
    const card = page.getByRole('article', { name: 'Stația meteo' });
    await card.getByRole('button', { name: 'Write chapter one' }).click();
    await expect(page).toHaveURL(new RegExp(`/write/s/${slug}/c/[a-z0-9]{8}$`));
    // The editor's bar names the chapter and its state (board D05: "Chapter 1 · Draft").
    await expect(page.getByText(/^Chapter 1 · Draft/).filter({ visible: true })).toBeVisible();
    // Nothing is said before the first change (board D05: no save words before typing).
    await expect(editorSaveStatus(page)).toHaveText('');
    // Hold the clock still, so the editor's 10-second autosave tick can't save between the typing
    // and the "Unsaved changes." check (on a slow runner it did, and the test saw "Saved at"
    // instead; CI-3). Saving on leaving the text doesn't wait on a timer, so it still runs.
    await page.clock.pauseAt(await page.evaluate(() => Date.now() + 200));

    await page.getByRole('textbox', { name: 'Chapter title' }).fill('Caietele bunicii');
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await text.click();
    await page.keyboard.type('Bunica mea notează vremea în fiecare dimineaţă.');
    await expect(editorSaveStatus(page)).toHaveText('Unsaved changes.');
    // The editor's bar says it at a glance (design books item 16; board D05 keeps the save words
    // in the bar only, NEWLOOK-7b).
    await expect(page.locator('[data-save-word]').filter({ visible: true })).toHaveText([
      'Not saved yet',
    ]);
    // Leaving the text saves at once.
    await page.getByRole('textbox', { name: 'Chapter title' }).focus();
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    // The bar says "Saved" (board D05: "Chapter 4 · Draft · Saved"; NEWLOOK-7b).
    const saveWords = page.locator('[data-save-word]').filter({ visible: true });
    await expect(saveWords).toHaveText(['Saved']);
    expect(
      runSql(
        `select draft_title || ' | ' || draft_body from public.chapters where code = '${firstChapterCode()}'`,
      ),
    ).toBe('Caietele bunicii | Bunica mea notează vremea în fiecare dimineață.');
    // The paper's foot: "7 words · 1 min read" (board D05).
    await expect(page.getByText(/^7 words · /).filter({ visible: true })).toBeVisible();
  });

  test('the toolbar works by keyboard, bold is stored as Markdown, and a typed <script> stays text', async ({
    browser,
  }) => {
    const code = firstChapterCode();
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/c/${code}`);
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await expect(text).toContainText('Bunica mea');

    // Every button is named and carries its shortcut.
    const toolbar = page.getByRole('toolbar', { name: 'Formatting' });
    for (const [name, keys] of [
      ['Bold', 'Control+B'],
      ['Italic', 'Control+I'],
      ['Heading', 'Control+Alt+2'],
      ['Quote', 'Control+Shift+9'],
      ['List', 'Control+Shift+8'],
      ['Link', 'Control+K'],
      ['Footnote', 'Control+Alt+F'],
    ]) {
      await expect(toolbar.getByRole('button', { name, exact: true })).toHaveAttribute(
        'aria-keyshortcuts',
        keys ?? '',
      );
    }
    // One tab stop, arrows move along the bar.
    await toolbar.getByRole('button', { name: 'Bold', exact: true }).focus();
    await page.keyboard.press('ArrowRight');
    await expect(toolbar.getByRole('button', { name: 'Italic', exact: true })).toBeFocused();
    await page.keyboard.press('End');
    await expect(toolbar.getByRole('button', { name: 'Footnote', exact: true })).toBeFocused();

    // Bold through the shortcut; a typed tag stays text.
    await text.click();
    await page.keyboard.press('End');
    await page.keyboard.press('Enter');
    await page.keyboard.press('ControlOrMeta+b');
    // The space is bold too, as most people type it; it is stored outside the marks (S1-E3-17).
    await page.keyboard.type('Important ');
    await page.keyboard.press('ControlOrMeta+b');
    await page.keyboard.type('<script>alert(1)</script>');
    await expect(toolbar.getByRole('button', { name: 'Bold', exact: true })).toHaveAttribute(
      'aria-pressed',
      'false',
    );
    await page.getByRole('textbox', { name: 'Chapter title' }).focus();
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    const stored = runSql(`select draft_body from public.chapters where code = '${code}'`);
    expect(stored).toContain('**Important**');
    expect(stored).toContain('\\<script\\>alert(1)\\</script\\>');
    expect(stored).not.toContain('<script>');
    await expect(text).toContainText('<script>alert(1)</script>');
  });

  test('a scene break is the four-diamond mark in the text and "* * *" when stored', async ({
    browser,
  }) => {
    const code = firstChapterCode();
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/c/${code}`);
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await expect(text).toContainText('Bunica mea');
    await text.click();
    await page.keyboard.press('End');
    await page.keyboard.press('ControlOrMeta+Enter');
    // Drawn as the toolbar's four diamonds (a mask in the meta colour), not a thin line (G9e).
    const sceneBreak = text.locator('hr');
    await expect(sceneBreak).toBeVisible();
    const look = await sceneBreak.evaluate((element) => {
      const style = getComputedStyle(element);
      return { mask: style.maskImage || style.webkitMaskImage, height: style.height };
    });
    expect(look.mask).toContain('svg');
    expect(look.height).toBe('28px');
    await page.getByRole('textbox', { name: 'Chapter title' }).focus();
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    expect(runSql(`select draft_body from public.chapters where code = '${code}'`)).toContain(
      '* * *',
    );
  });

  test('the autosave saves on its own half a second after typing stops', async ({ browser }) => {
    const code = firstChapterCode();
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/c/${code}`);
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await text.click();
    await page.keyboard.press('End');
    await page.keyboard.type(' Încă o propoziție.');
    // No blur: the pause after typing saves it (user story 5.5: "Saving…" half a second after
    // typing stops); the 10-second tick is only the retry.
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/, { timeout: 5_000 });
    expect(runSql(`select draft_body from public.chapters where code = '${code}'`)).toContain(
      'Încă o propoziție.',
    );
    await expect(page.getByRole('link', { name: 'Continue chapter 1' })).toHaveCount(0);
  });

  test('teen_17 can’t open adult_writer’s chapter; a visitor is sent to log in', async ({
    browser,
    page,
  }) => {
    const code = firstChapterCode();
    const teenPage = await openAsPersona(browser, 'teen_17', `/write/s/${slug}/c/${code}`);
    await expect(teenPage.getByText('Chapter not found on this account.')).toBeVisible();
    // JOIN-FIX (Robert, 12 Dec 2026): a visitor goes straight to log in, which comes back here.
    await page.goto(`/write/s/${slug}/c/${code}`);
    const backHere = encodeURIComponent(`/write/s/${slug}/c/${code}`);
    await expect(page).toHaveURL(new RegExp(`/sign-in\\?next=${backHere}$`));
  });

  test('"Continue chapter 1" on the card opens the editor again', async ({ browser }) => {
    const page = await openAsPersona(browser, 'adult_writer', '/write');
    const card = page.getByRole('article', { name: 'Stația meteo' });
    await card.getByRole('link', { name: 'Continue chapter 1' }).click();
    await expect(page.getByRole('textbox', { name: 'Chapter title' })).toHaveValue(
      'Caietele bunicii',
    );
  });

  test.describe('every view is accessible, fits the width and draws no doodle', () => {
    for (const view of everyView(['/write/s/statia-meteo-seed01/c/__CODE__'])) {
      test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
        page,
      }) => {
        // The account's own language wins over the device's (S1-E1-04), so it is set to the view's
        // language first; otherwise the check races the profile load.
        runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
        await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
        await checkScreen(page, {
          ...view,
          address: view.address.replace('__CODE__', firstChapterCode()),
        });
        await expectNoDoodles(page);
      });
    }
  });
});
