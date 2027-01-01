/**
 * The poem editor and reader in a real browser (LAYOUTS-4; Robert, 27 Nov 2026, 17:34 UTC: "Yes,
 * as drawn"; boards D15-EditorPoem and B17-ReaderPoem).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves (board D15's "How it acts" note, the March part):
 * 1. the bar is "Formatting, poem layout"; Tab indents the line one step (four non-breaking spaces
 *    once saved) and Shift+Tab takes it back; Stanza break starts a new stanza; Poem title makes a
 *    level-3 heading;
 * 2. "This poem" beside the paper: Centre saves the alignment, and the paper's foot counts the
 *    lines and stanzas (the panel's own count line is only for the sheet under 1024 px);
 * 3. a reader sees " · a poem" on the place line (board B17; NEWLOOK-5b's wording), a centred poem in the middle with its indents left
 *    out, and the poem title in Literata 600 22/30;
 * 4. the editor passes axe at 390, 768 and 1440 px, light and night, ro and en, and the look
 *    check by day and at night.
 * Test data: one chapter made in SQL on adult_writer's seed story "The girl who fixed radios";
 * only that chapter is removed after.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { editorSaveStatus } from './support/chapterEditor';
import { runSql } from './support/database';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000002';
const slug = 'the-girl-who-fixed-radios-seed02';
const code = 'poemlay1';
const editorAddress = `/write/s/${slug}/c/${code}`;
const NBSP = '\u00a0';

/** The personas' user IDs (supabase/seed.sql). Used only in SQL, never on screen. */
const personaIds: Partial<Record<SignInPersonaName, string>> = {
  adult_writer: '00000000-0000-4000-8000-000000000001',
  teacher: '00000000-0000-4000-8000-000000000007',
};

/** Removes this spec's chapter and puts the personas' language back. */
function cleanUp() {
  runSql(`delete from public.chapters where code = '${code}';
    update public.stories set first_published_at = null, last_chapter_published_at = null
    where id = '${storyId}';`);
  const ids = Object.values(personaIds).map((id) => `'${id}'`);
  runSql(`update public.profiles set locale = 'ro' where id in (${ids.join(', ')});`);
}

/** An empty draft poem for the writer to fill. */
function seedDraft() {
  cleanUp();
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, layout)
    values ('${storyId}', '${personaIds.adult_writer}', '${code}', 1, 'The register', '', 0,
      'draft', 'poem');`);
}

/** Opens a page in English as a persona, in a fresh browser context. */
async function openAsPersona(browser: Browser, persona: SignInPersonaName, path: string) {
  runSql(`update public.profiles set locale = 'en' where id = '${personaIds[persona] ?? ''}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** One column of the chapter's row. */
function storedColumn(column: string): string {
  return runSql(`select ${column} from public.chapters where code = '${code}'`);
}

test.describe('poem layout (LAYOUTS-4)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedDraft);
  test.afterAll(cleanUp);

  test('a writer indents with Tab, breaks stanzas, adds a poem title and centres the poem', async ({
    browser,
  }) => {
    const page = await openAsPersona(browser, 'adult_writer', editorAddress);
    const bar = page.getByRole('toolbar', { name: 'Formatting, poem layout' });
    await expect(bar).toBeVisible();

    // Criterion 1: Tab indents the line, Shift+Tab takes a step back, Stanza break splits.
    const text = page.getByRole('textbox', { name: 'Chapter text' });
    await text.click();
    // A poem title first (a level-3 heading), from the bar; Enter leaves it for the first stanza.
    await bar.getByRole('button', { name: 'Poem title' }).click();
    // The toolbar hands the focus back to the text; wait for it so no key is lost.
    await expect(text).toBeFocused();
    await page.keyboard.type('The register');
    await page.keyboard.press('Enter');
    await page.keyboard.type('Every Thursday the cage goes down');
    await page.keyboard.press('Enter');
    await page.keyboard.press('Tab');
    await page.keyboard.press('Tab');
    await page.keyboard.press('Shift+Tab');
    await page.keyboard.type('and every Thursday I count it:');
    await bar.getByRole('button', { name: 'Stanza break' }).click();
    // The toolbar hands the focus back to the text; wait for it so no key is lost.
    await expect(text).toBeFocused();
    await page.keyboard.type('Nobody signed the note.');

    // Criterion 2: the paper's foot follows the text. From 1024 px the count sits there only;
    // the panel's own count line is for the narrower sheet (board D15, NEWLOOK-7b).
    const panel = page.getByRole('complementary', { name: 'This poem' });
    await expect(page.getByText(/18 words · 3 lines · 2 stanzas/)).toBeVisible();

    await page.getByRole('textbox', { name: 'Chapter title' }).focus();
    await expect(editorSaveStatus(page)).toHaveText(/Saved at \d/);
    expect(storedColumn('draft_body')).toBe(
      `### The register\n\nEvery Thursday the cage goes down  \n${NBSP.repeat(4)}and every Thursday I count it:\n\nNobody signed the note.`,
    );

    // The Preview keeps the gap between the two stanzas (tester feedback, 29 Nov 2026: it ran
    // them into one block, because the paragraph margin beat the gap between blocks). It is the
    // reader's own gap, 24 px, since the preview uses the reader's text styles (S1-E3-22).
    // The editor bar's Preview (the publish panel, which has one too, is closed here).
    await page.getByRole('button', { name: 'Preview', exact: true }).first().click();
    const previewStanzas = page.getByRole('dialog').locator('.tmc-poem p');
    await expect(previewStanzas).toHaveCount(2);
    const stanzaGap = await previewStanzas
      .nth(1)
      .evaluate((stanza) => getComputedStyle(stanza).marginTop);
    expect(stanzaGap).toBe('24px');
    await page.getByRole('dialog').getByRole('button', { name: 'Close' }).click();

    // Centre, from the panel: saved, and the bar's Centre shows as pressed.
    // The segment's radio lies over its words, so the click goes to the radio.
    await panel.getByRole('radio', { name: 'Center', exact: true }).click();
    await expect.poll(() => storedColumn('poem_alignment')).toBe('centre');
    await expect(bar.getByRole('button', { name: 'Center' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    await expect(page.locator('.tmc-chapter-text--editor.tmc-poem--centre')).toBeVisible();
    await expectNoDoodles(page);
    await page.context().close();
  });

  test('a reader sees the poem centred, its title and " · a poem" on the place line', async ({
    browser,
  }) => {
    runSql(`update public.chapters set status = 'published', published_title = draft_title,
        published_body = draft_body, published_word_count = 15, first_published_at = now()
      where code = '${code}';`);
    runSql(`update public.stories set first_published_at = coalesce(first_published_at, now()),
        last_chapter_published_at = now() where id = '${storyId}';`);
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/${code}`);
    await expect(page.getByText(/· a poem$/).first()).toBeVisible();

    // Criterion 3: centred lines, the indent left out, and the title in the board's type.
    const lines = page.locator('.tmc-poem--centre .tmc-poem-line');
    await expect(lines).toHaveText([
      'Every Thursday the cage goes down',
      'and every Thursday I count it:',
      'Nobody signed the note.',
    ]);
    const style = await lines.nth(1).evaluate((line) => {
      const stanza = line.parentElement ?? line;
      return {
        align: getComputedStyle(stanza).textAlign,
        padding: getComputedStyle(line).paddingInlineStart,
      };
    });
    expect(style).toEqual({ align: 'center', padding: '0px' });
    const title = page.locator('.tmc-poem h3');
    await expect(title).toHaveText('The register');
    const titleType = await title.evaluate((heading) => {
      const computed = getComputedStyle(heading);
      return `${computed.fontWeight} ${computed.fontSize}/${computed.lineHeight}`;
    });
    expect(titleType).toBe('600 22px/30px');
    await page.context().close();
  });

  test('a left poem hangs a long line under its own indent', async ({ browser }) => {
    runSql(`update public.chapters set poem_alignment = 'left' where code = '${code}';`);
    const page = await openAsPersona(browser, 'teacher', `/s/${slug}/${code}`);
    await page.setViewportSize({ width: 1440, height: 900 });
    const indented = page.locator('.tmc-poem-line.tmc-poem-indent-1');
    await expect(indented).toHaveText('and every Thursday I count it:');
    // One step (1.5 em) plus the 1.4 em hang (board B17, NEWLOOK-5b), pulled back by the hang on
    // the first line.
    const box = await indented.evaluate((line) => {
      const computed = getComputedStyle(line);
      const em = Number.parseFloat(computed.fontSize);
      return {
        padding: Number.parseFloat(computed.paddingInlineStart) / em,
        textIndent: Number.parseFloat(computed.textIndent) / em,
      };
    });
    expect(box.padding).toBeCloseTo(2.9, 1);
    expect(box.textIndent).toBeCloseTo(-1.4, 1);
    await page.context().close();
  });

  test('a writer turns line numbers on for readers and rates the poem above its book (D15)', async ({
    browser,
  }) => {
    const fiveLines = 'One  \nTwo  \nThree  \nFour  \nFive';
    runSql(`update public.chapters set draft_body = '${fiveLines}', published_body = '${fiveLines}',
        show_line_numbers = false, own_rating = null where code = '${code}';`);
    const bookRating = runSql(`select rating from public.stories where id = '${storyId}'`);
    const page = await openAsPersona(browser, 'adult_writer', `/write/s/${slug}/c/${code}`);
    // The editor always shows every fifth line's number beside the text (board D15).
    await expect(page.locator('.tmc-poem-gutter-number')).toHaveText(['5']);
    // Readers see them only once the switch is on.
    const lineNumbers = page.getByRole('switch', { name: 'Line numbers' });
    await expect(lineNumbers).toHaveAttribute('aria-checked', 'false');
    await lineNumbers.click();
    await expect.poll(() => storedColumn('show_line_numbers')).toBe('t');
    // A higher rating is the poem's own; the book's own rating is stored as none.
    const rating = page.getByLabel('Rating', { exact: true });
    await rating.selectOption('16_plus');
    await expect.poll(() => storedColumn('own_rating')).toBe('16_plus');
    await rating.selectOption(bookRating);
    await expect.poll(() => storedColumn('own_rating')).toBe('');
    await page.context().close();

    // A reader now sees the fifth line's number in the margin.
    const reader = await openAsPersona(browser, 'teacher', `/s/${slug}/${code}`);
    await expect(reader.locator('.tmc-poem-line[data-line-number="5"]')).toHaveText('Five');
    await reader.context().close();
  });

  test('the poem editor passes axe on every screen and the look check by day and at night', async ({
    browser,
  }) => {
    test.setTimeout(300_000);
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    for (const view of everyView([editorAddress])) {
      runSql(
        `update public.profiles set locale = '${view.language}' where id = '${personaIds.adult_writer ?? ''}';`,
      );
      await checkScreen(page, view);
    }
    await context.close();
    runSql(
      `update public.profiles set locale = 'en' where id = '${personaIds.adult_writer ?? ''}';`,
    );
    await expectLookRulesByDayAndNight(browser, 'adult_writer', editorAddress, (ready) =>
      expect(ready.getByRole('toolbar', { name: 'Formatting, poem layout' })).toBeVisible(),
    );
  });
});
