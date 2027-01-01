/**
 * The writing timer in the chapter editor, in a real browser (story S1-E3-30, boards D29 to D32).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - nothing about time shows until the writer opens the timer;
 * - a countdown counts the words written and pasted since Start, and ends by the clock, also when
 *   the tab slept; the focus stays in the text;
 * - a word target shows its bar, then "Target reached", and says nothing at the end; on a phone
 *   the row stays as high as it was;
 * - pause, continue, stop, start again and close work, by keyboard too;
 * - a stopwatch counts up, and a wrong number is named beside its field;
 * - the timer goes on in the next chapter, and nothing is stored in the browser or sent;
 * - the row stays in Focus mode, and a recipe and a how-to guide have the timer too;
 * - the panel and the row pass axe and the look rules and fit at 390, 768 and 1440 px,
 *   and from 320 px in every other language.
 * Test data: two chapters of the seed story "Stația meteo" (adult_writer) and the test cookbook;
 * both are deleted after, and the languages it opens are closed again.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import {
  cookbookSlug,
  cookbookWriterEmail,
  howToDraftCode,
  recipeDraftCode,
  removeCookbook,
  seedCookbook,
  setCookbookMemberLanguage,
} from './support/cookbook';
import { runSql } from './support/database';
import { signInTestMember } from './support/longContent';
import { expectLookRules } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser } from './support/personas';
import {
  closeReleasedLanguages,
  openReleasedLanguages,
  releasedLanguages,
} from './support/releasedLanguages';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';
const addressOf = (code: string) => `/write/s/${slug}/c/${code}`;

/** Removes the chapters this spec made and puts the writer's language back. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Makes two chapters of five words each. */
function seedChapters() {
  cleanUp();
  runSql(`
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count)
    values ('${storyId}', '${writerId}', 'timerch1', 1, 'Rain', 'It rained all night long.', 5),
           ('${storyId}', '${writerId}', 'timerch2', 2, 'Sun', 'Then the sun came out.', 5);`);
}

/** Opens the first chapter in English, with a clock the test can move. */
async function openEditor(browser: Browser): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.clock.install();
  await page.goto(addressOf('timerch1'));
  await expect(textOf(page)).toContainText('It rained');
  return page;
}

const textOf = (page: Page) => page.getByRole('textbox', { name: 'Chapter text' });
const timerButton = (page: Page) => page.getByRole('button', { name: 'Timer', exact: true });
const panelOf = (page: Page) => page.getByRole('dialog', { name: 'Timer' });
const rowOf = (page: Page) => page.getByRole('group', { name: 'Timer' });
const spokenWords = (page: Page) => page.getByTestId('timer-announcement');

/** Opens the panel, changes what the test needs and presses Start. */
async function startTimer(
  page: Page,
  settings: { kind?: 'Stopwatch'; minutes?: string; target?: string } = {},
) {
  await timerButton(page).click();
  const panel = panelOf(page);
  if (settings.kind !== undefined) await panel.getByText(settings.kind).click();
  if (settings.minutes !== undefined) await panel.getByLabel('Minutes').fill(settings.minutes);
  if (settings.target !== undefined) await panel.getByLabel('Word target').fill(settings.target);
  await panel.getByRole('button', { name: 'Start' }).click();
  await expect(panel).toHaveCount(0);
}

/** What the browser keeps, without the place in the text that the editor itself remembers. */
function storedKeys(page: Page): Promise<string[]> {
  return page.evaluate(() =>
    Object.keys(localStorage)
      .filter((key) => key !== 'remembered-write_caret')
      .sort(),
  );
}

/** Writes at the end of the chapter. */
async function write(page: Page, words: string) {
  await textOf(page).click();
  await page.keyboard.press('Control+End');
  await page.keyboard.type(words);
}

test.describe('writing timer (S1-E3-30)', () => {
  test.describe.configure({ mode: 'default' });
  test.beforeEach(seedChapters);
  test.afterAll(() => {
    cleanUp();
    removeCookbook();
    closeReleasedLanguages();
  });

  test('a countdown counts the words and ends by the clock, and the writer stays in the text', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    await expect(rowOf(page)).toHaveCount(0);
    await expect(spokenWords(page)).toHaveText('');
    const storedBefore = await storedKeys(page);
    await startTimer(page);
    await expect(textOf(page)).toBeFocused();
    await expect(rowOf(page)).toContainText(/2[45]:\d\d\s*left/);
    await expect(rowOf(page)).toContainText('0 words');
    await expect(spokenWords(page)).toHaveText('Timer started, 25 minutes');
    await write(page, ' Nobody slept.');
    await expect(rowOf(page)).toContainText('2 words');
    // A paste counts too.
    await textOf(page).evaluate((text) => {
      const clipboardData = new DataTransfer();
      clipboardData.setData('text/plain', ' The river rose');
      text.dispatchEvent(
        new ClipboardEvent('paste', { clipboardData, bubbles: true, cancelable: true }),
      );
    });
    await expect(rowOf(page)).toContainText('5 words');
    await expect(page.getByTestId('timer-target-bar')).toHaveCount(0);
    // The button goes to the row while the timer runs; no second panel opens.
    await timerButton(page).click();
    await expect(rowOf(page)).toBeFocused();
    await expect(panelOf(page)).toHaveCount(0);
    // The computer sleeps for an hour: the clock jumps and the timers fire once.
    await textOf(page).click();
    await page.clock.fastForward('01:00:00');
    await expect(rowOf(page)).toContainText('25 minutes');
    await expect(rowOf(page)).toContainText('5 words written');
    await expect(spokenWords(page)).toHaveText('Time’s up. 25 minutes, 5 words written.');
    await expect(textOf(page)).toBeFocused();
    expect(await storedKeys(page)).toEqual(storedBefore);
    await page.context().close();
  });

  test('a word target shows its bar, then that it is reached, and nothing at the end', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    await startTimer(page, { target: '4' });
    await write(page, ' One two');
    await expect(rowOf(page)).toContainText('2 of 4 words');
    await expect(page.getByTestId('timer-target-bar')).toBeVisible();
    await write(page, ' three four five');
    await expect(rowOf(page)).toContainText('Target reached');
    await expect(rowOf(page)).toContainText('5 words');
    await expect(page.getByTestId('timer-target-bar')).toHaveCount(0);
    await rowOf(page).getByRole('button', { name: 'Stop' }).click();
    await expect(rowOf(page)).toContainText('5 words written');
    await expect(rowOf(page)).not.toContainText('Target');
    await expect(rowOf(page)).toContainText('Less than a minute');
    await page.context().close();
  });

  test('on a phone the row stays as high as it was when the target is reached', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    for (const width of [390, 320]) {
      await page.setViewportSize({ width, height: 844 });
      await startTimer(page, { target: '4' });
      await write(page, ' One two');
      await expect(rowOf(page)).toContainText('2 of 4 words');
      const before = (await rowOf(page).boundingBox())?.height;
      await write(page, ' three four five');
      // The number of words is still there for a screen reader.
      await expect(rowOf(page)).toContainText('5 wordsTarget reached');
      expect((await rowOf(page).boundingBox())?.height, `at ${width} px`).toBe(before);
      await rowOf(page).getByRole('button', { name: 'Stop' }).click();
      await rowOf(page).getByRole('button', { name: 'Close' }).click();
    }
    await page.context().close();
  });

  test('pause, continue, stop, start again and close work from the keyboard', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    await startTimer(page, { minutes: '10' });
    const row = rowOf(page);
    await page.clock.fastForward('02:00');
    await row.getByRole('button', { name: 'Pause' }).press('Enter');
    await expect(row).toContainText('Paused');
    const pausedAt = await row.getByText(/^\d\d:\d\d$/).textContent();
    await page.clock.fastForward('30:00');
    await expect(row.getByText(/^\d\d:\d\d$/)).toHaveText(pausedAt ?? '');
    // The same button says Continue now and keeps the focus.
    await expect(row.getByRole('button', { name: 'Continue' })).toBeFocused();
    await page.keyboard.press('Enter');
    await expect(row).toContainText('left');
    await page.clock.fastForward('03:00');
    await row.getByRole('button', { name: 'Stop' }).press('Enter');
    await expect(row).toContainText('5 minutes');
    await expect(row).toBeFocused();
    await expect(spokenWords(page)).toHaveText('5 minutes, 0 words written.');
    await row.getByRole('button', { name: 'Start again' }).press('Enter');
    await expect(row).toContainText(/(10:00|09:5\d)\s*left/);
    await expect(textOf(page)).toBeFocused();
    await row.getByRole('button', { name: 'Stop' }).click();
    await row.getByRole('button', { name: 'Close the timer' }).click();
    await expect(row).toHaveCount(0);
    await expect(timerButton(page)).toBeFocused();
    await page.context().close();
  });

  test('a stopwatch counts up, and a wrong number is named beside its field', async ({
    browser,
  }) => {
    const page = await openEditor(browser);
    await timerButton(page).click();
    const panel = panelOf(page);
    await panel.getByLabel('Minutes').fill('200');
    await panel.getByRole('button', { name: 'Start' }).click();
    await expect(panel.getByText('Write a number from 1 to 180.')).toBeVisible();
    await expect(panel.getByLabel('Minutes')).toBeFocused();
    await panel.getByLabel('Minutes').fill('20');
    await panel.getByLabel('Word target').fill('0');
    await page.keyboard.press('Enter');
    await expect(panel.getByText('Write 1 or more, or leave it empty.')).toBeVisible();
    await expect(panel.getByLabel('Word target')).toBeFocused();
    await page.keyboard.press('Escape');
    await expect(panel).toHaveCount(0);
    await expect(timerButton(page)).toBeFocused();
    // Tabbing past Start leaves the panel and closes it; so does a press on the page.
    await timerButton(page).click();
    await panel.getByRole('button', { name: 'Start' }).press('Tab');
    await expect(panel).toHaveCount(0);
    await timerButton(page).click();
    await expect(panel).toBeVisible();
    await textOf(page).click({ position: { x: 20, y: 20 } });
    await expect(panel).toHaveCount(0);
    await timerButton(page).click();
    await panel.getByText('Stopwatch').click();
    await expect(panel.getByLabel('Minutes')).toHaveCount(0);
    await expect(panel.getByLabel('Sound at the end')).toHaveCount(0);
    await panel.getByRole('button', { name: 'Start' }).click();
    await page.clock.fastForward('06:00');
    await expect(rowOf(page)).toContainText(/06:\d\d/);
    await page.context().close();
  });

  test('the timer goes on in another chapter and the words add up', async ({ browser }) => {
    const page = await openEditor(browser);
    await startTimer(page);
    await write(page, ' One two.');
    await expect(rowOf(page)).toContainText('2 words');
    await page.clock.fastForward('05:00');
    await expect(page.getByTestId('save-status')).toHaveText(/Saved at/);
    // The same way the site's own links go to another chapter, without loading the page again.
    await page.evaluate((address) => {
      history.pushState({}, '', address);
      dispatchEvent(new PopStateEvent('popstate', { state: {} }));
    }, addressOf('timerch2'));
    await expect(textOf(page)).toContainText('Then the sun');
    await expect(rowOf(page)).toContainText(/(20:00|19:\d\d)\s*left/);
    await write(page, ' Three.');
    await expect(rowOf(page)).toContainText('3 words');
    await page.context().close();
  });

  test('the row stays in Focus mode', async ({ browser }) => {
    const page = await openEditor(browser);
    await startTimer(page);
    await page.getByRole('button', { name: 'Focus mode' }).click();
    await expect(rowOf(page)).toBeInViewport();
    await expect(rowOf(page)).toContainText('left');
    await page.context().close();
  });

  for (const [kind, code, layout] of [
    ['recipe', recipeDraftCode, 'Recipe'],
    ['how-to guide', howToDraftCode, 'How-to'],
  ] as const) {
    test(`a ${kind} has the timer too and counts its words`, async ({ browser }) => {
      seedCookbook();
      setCookbookMemberLanguage(cookbookWriterEmail, 'en');
      const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
      await signInTestMember(context, cookbookWriterEmail);
      const page = await context.newPage();
      await page.goto(`/write/s/${cookbookSlug}/c/${code}`);
      // The draft is still prose; the segment's radio lies over its words.
      await page.getByRole('radio', { name: layout }).click();
      await startTimer(page);
      await expect(rowOf(page)).toContainText('0 words');
      const field = page.locator('main textarea').first();
      await field.click();
      await page.keyboard.press('Control+End');
      await page.keyboard.type(' stir it slowly');
      await expect(rowOf(page)).toContainText('3 words');
      await expectNoOverlaps(page, `the timer over a ${kind}`);
      await context.close();
      removeCookbook();
    });
  }

  test('the longest words fit in every other language, from 320 px', async ({ browser }) => {
    test.slow();
    openReleasedLanguages();
    for (const language of releasedLanguages()) {
      runSql(`update public.profiles set locale = '${language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      await context.addInitScript(([key, code]) => localStorage.setItem(key, code), [
        LANGUAGE_STORAGE_KEY,
        language,
      ] as const);
      const page = await context.newPage();
      for (const width of [320, 390, 1440]) {
        const where = `${language} at ${width} px`;
        await page.setViewportSize({ width, height: 900 });
        await page.goto(addressOf('timerch1'));
        await page.locator('#writing-timer-button').click();
        const panel = page.getByRole('dialog');
        await panel.getByRole('textbox').last().fill('500');
        await expectNoOverlaps(page, `the panel in ${where}`);
        await panel.getByRole('textbox').last().press('Enter');
        const row = page.locator('#writing-timer-row');
        await expect(row).toBeVisible();
        await expectNoOverlaps(page, `the running timer in ${where}`);
        await row.getByRole('button').last().click();
        await expectNoOverlaps(page, `the ended timer in ${where}`);
        const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
        expect(pageWidth, where).toBeLessThanOrEqual(width);
      }
      await context.close();
    }
  });

  for (const view of everyView([addressOf('timerch1')])) {
    test(`the panel and the row fit at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      const button = page.getByRole('button', { name: /^(Timer|Cronometru)$/ });
      const panel = page.getByRole('dialog', { name: /^(Timer|Cronometru)$/ });
      await checkScreen(page, view, () => button.click());
      await expectLookRules(page);
      await panel.getByRole('textbox').last().fill('500');
      await panel.getByRole('button', { name: /^(Start|Pornește)$/ }).click();
      const row = page.getByRole('group', { name: /^(Timer|Cronometru)$/ });
      await expect(row).toBeVisible();
      await expectLookRules(page);
      await expectNoOverlaps(page, 'the running timer');
      await row.getByRole('button').last().click();
      await expect(row.getByRole('button')).toHaveCount(2);
      await expectNoOverlaps(page, 'the ended timer');
      const pageWidth = await page.evaluate(() => document.documentElement.scrollWidth);
      expect(pageWidth).toBeLessThanOrEqual(view.width);
      await context.close();
    });
  }
});
