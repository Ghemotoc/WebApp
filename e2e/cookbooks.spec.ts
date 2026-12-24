/**
 * Cookbooks and guides in a real browser, from the editor to the kitchen table (COOK-QA; the
 * cookbooks plan's last row, and Robert's switch-on of 22 Dec 2026, 20:30 UTC).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * 1. a writer picks Recipe or How-to under "Layout" on a Non-fiction chapter; publishing with
 *    empty boxes is refused with a list of what is missing (safety notes included once the work
 *    is risky); filled in, the chapter publishes and readers see it;
 * 2. a reader scales the servings, ticks ingredients that stay ticked after a reload, runs a
 *    step's timer, goes through the cook view by keyboard and prints;
 * 3. a writer adds a photo of the dish and one of a step with their alt text; readers see them once
 *    a moderator approved them, each in its place, in the recipe and in the cook view (S1-E3-14);
 * 4. the story page lists the recipes with their times and filters them, and the Cookbooks and
 *    guides shelf holds the book;
 * 5. size and fit (Robert's rules, 11 Dec 2026): on the story page, the recipe, the guide, both
 *    editors and the cook view nothing scrolls sideways, overlaps or is cut, from 320 to 1920 px,
 *    in Romanian and with every interface text 40% longer;
 * 6. the pages keep to the look rules by day and at night, and pass axe at 390, 768 and 1440 px,
 *    light and night, in Romanian and English.
 * People and data: a throwaway writer and reader and their own small book
 * (e2e/support/cookbook.ts), so no seed persona or story changes.
 */
import { type Browser, type Locator, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';
import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { openPublishSheet } from './support/chapterEditor';
import {
  cookbookPicturesSql,
  cookbookReaderEmail,
  cookbookSlug,
  cookbookTitle,
  cookbookWriterEmail,
  howToCode,
  howToDraftCode,
  recipeCode,
  recipeDraftCode,
  removeCookbook,
  seedCookbook,
  setCookbookMemberLanguage,
  switchPictureUploads,
} from './support/cookbook';
import { expectCutTextKeepsFullName } from './support/cutText';
import { runSql } from './support/database';
import { signInTestMember } from './support/longContent';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expectNoOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { approveWaitingPictures } from './support/pictures';

const storyAddress = `/s/${cookbookSlug}`;
const recipeAddress = `${storyAddress}/${recipeCode}`;
const howToAddress = `${storyAddress}/${howToCode}`;

/** The editor's address of one of the book's chapters. */
const editorAddress = (code: string) => `/write${storyAddress}/c/${code}`;

/** The widths the size and fit rules name (Robert, 11 Dec 2026, item 3). */
const fitWidths = [320, 390, 768, 1024, 1440, 1920] as const;

/** One way of opening the book's pages. */
interface Visit {
  email: string;
  language?: 'en' | 'ro';
  theme?: 'light' | 'night';
  width?: number;
  /** Every interface text about 40% longer (src/lib/pseudo-locale.ts). */
  pseudoLocale?: boolean;
}

/**
 * Opens a fresh browser signed in as one of the two members.
 *
 * @param browser - the test's browser
 * @param visit - who looks, and at which width, language and theme
 * @returns a page, not yet on any address
 */
async function openAs(browser: Browser, visit: Visit): Promise<Page> {
  const language = visit.language ?? 'en';
  // The account's own language wins on every device (S1-E1-04), so it is set there too.
  setCookbookMemberLanguage(visit.email, language);
  const context = await browser.newContext({
    viewport: { width: visit.width ?? 1440, height: 900 },
  });
  await signInTestMember(context, visit.email);
  await context.addInitScript(
    ([languageKey, chosenLanguage, themeKey, theme, pseudoKey, isPseudo]) => {
      localStorage.setItem(languageKey, chosenLanguage);
      localStorage.setItem(themeKey, theme);
      if (isPseudo) localStorage.setItem(pseudoKey, 'on');
    },
    [
      LANGUAGE_STORAGE_KEY,
      language,
      THEME_STORAGE_KEY,
      visit.theme ?? 'light',
      PSEUDO_LOCALE_STORAGE_KEY,
      visit.pseudoLocale ?? false,
    ] as const,
  );
  const page = await context.newPage();
  // Without motion the page settles at once, so nothing is measured halfway through a fade.
  await page.emulateMedia({ reducedMotion: 'reduce' });
  return page;
}

/** Opens an address and waits until its data is in and its loading shapes are gone. */
async function openSettled(page: Page, address: string): Promise<void> {
  await page.goto(address);
  await expect(page.locator('main')).toBeVisible();
  await page.waitForLoadState('networkidle');
  await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 15_000 });
}

/** Waits until the database holds the layout just picked. */
async function expectLayoutStored(code: string, layout: 'recipe' | 'how_to'): Promise<void> {
  await expect
    .poll(() => runSql(`select layout from public.chapters where code = '${code}'`))
    .toBe(layout);
}

/** Presses Publish and says yes in the sheet. */
async function publishNow(page: Page): Promise<void> {
  const sheet = await openPublishSheet(page);
  await sheet.getByRole('button', { name: /^Publish chapter \d+$/ }).click();
}

/** A 1 by 1 pixel PNG, enough for the local picture check. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

/**
 * Adds a photo to one place of a recipe, through the same dialog as a picture in the text.
 *
 * @param page - the recipe in the editor
 * @param place - whose button to press: "Photo of the dish" or "Step 2"
 * @param alt - the photo's alt text
 */
async function addPhoto(page: Page, place: string, alt: string): Promise<void> {
  await page.getByRole('button', { name: `Add picture: ${place}` }).click();
  const dialog = page.getByRole('dialog', { name: 'Add a picture' });
  await dialog
    .getByLabel('Picture', { exact: true })
    .setInputFiles({ name: 'photo.png', mimeType: 'image/png', buffer: tinyPng });
  await dialog.getByRole('textbox', { name: 'Alt text' }).fill(alt);
  await dialog.getByRole('button', { name: 'Add the picture' }).click();
  await expect(dialog).toBeHidden();
  await expect(page.getByRole('figure', { name: `Picture: ${place}` })).toBeVisible();
}

/** What a reader finds in the published recipe or guide, as one line of text per box. */
function publishedFields(code: string): Record<string, unknown> {
  const stored = runSql(
    `select published_layout_fields from public.chapters where code = '${code}'`,
  );
  return JSON.parse(stored) as Record<string, unknown>;
}

/** Checks one page or dialog for size and fit: sideways scroll, overlaps and cut text. */
async function expectFits(page: Page, where: string): Promise<void> {
  const { pageWidth, windowWidth } = await page.evaluate(() => ({
    pageWidth: document.documentElement.scrollWidth,
    windowWidth: window.innerWidth,
  }));
  const wide = pageWidth > windowWidth ? await elementsPastTheEdge(page) : '';
  expect(pageWidth, `${where} scrolls sideways: ${wide}`).toBeLessThanOrEqual(windowWidth);
  await expectNoOverlaps(page, where);
  await expectCutTextKeepsFullName(page, where);
}

/** The button that opens the cook view, whatever the language. */
function cookViewButton(page: Page): Locator {
  return page.locator('section[aria-labelledby="recipe-steps"]').getByRole('button').first();
}

test.describe('cookbooks and guides (COOK-QA)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    seedCookbook();
    switchPictureUploads('on');
  });
  test.afterAll(() => {
    switchPictureUploads('off');
    removeCookbook();
  });

  test('a writer publishes a recipe once its required boxes are filled in', async ({ browser }) => {
    const page = await openAs(browser, { email: cookbookWriterEmail });
    await openSettled(page, editorAddress(recipeDraftCode));
    // The segment's radio lies over its words, so the click goes to the radio.
    await page
      .getByRole('group', { name: 'Layout' })
      .getByRole('radio', { name: 'Recipe' })
      .click();
    await expectLayoutStored(recipeDraftCode, 'recipe');

    // Step 1: publishing an empty recipe is refused, with what is missing.
    await publishNow(page);
    const missing = page.locator('#missing-parts');
    await expect(missing.getByRole('listitem')).toHaveText([
      'Serves',
      'Prep or cook time',
      'At least one ingredient',
      'At least one step',
    ]);
    // The dialog is gone and focus is on the list, so nothing hides what to do next.
    await expect(page.getByRole('dialog', { name: /^Publish/ })).toHaveCount(0);
    await expect(page.locator('#missing-parts')).toBeFocused();

    // Step 2: fill in only what is asked for, and two ticks.
    await page.getByRole('textbox', { name: 'Serves', exact: true }).fill('2');
    await page.getByRole('textbox', { name: 'Cook', exact: true }).fill('20');
    await page.getByRole('button', { name: 'Add ingredient' }).click();
    await page.getByRole('textbox', { name: 'Amount' }).fill('1 1/2');
    // dl is the measure of Nordic recipes (S1-E18-18).
    await page.getByRole('combobox', { name: 'Unit' }).selectOption({ label: 'deciliters (dl)' });
    await page.getByRole('textbox', { name: 'Ingredient', exact: true }).fill('flour');
    await page.getByRole('button', { name: 'Add step' }).click();
    await page.getByRole('textbox', { name: 'Step 1' }).fill('Whisk, rest, then fry thin.');
    await page.getByRole('button', { name: 'Gluten', exact: true }).click();
    await page.getByRole('button', { name: 'Vegetarian' }).click();
    await expect(missing).toHaveCount(0);
    await expectNoDoodles(page);

    // Step 3: now it publishes, and the reader's page shows it.
    await publishNow(page);
    await expect
      .poll(() => runSql(`select status from public.chapters where code = '${recipeDraftCode}'`))
      .toBe('published');
    expect(publishedFields(recipeDraftCode)).toMatchObject({
      serves: { amount: 2 },
      cook_minutes: 20,
      ingredients: [{ quantity: 1.5, unit: 'dl', item: 'flour' }],
      steps: [{ text: 'Whisk, rest, then fry thin.' }],
      allergens: ['gluten'],
      diet: ['vegetarian'],
    });
    await openSettled(page, `${storyAddress}/${recipeDraftCode}`);
    await expect(page.getByRole('group', { name: 'Recipe' })).toContainText('1.5 dl');
  });

  test('a writer publishes a guide, with safety notes once the work is risky', async ({
    browser,
  }) => {
    const page = await openAs(browser, { email: cookbookWriterEmail, width: 1024 });
    await openSettled(page, editorAddress(howToDraftCode));
    // At this width the five layouts are one drop-down (the recipe test uses the wide track).
    await page.getByRole('combobox', { name: 'Layout' }).selectOption('how_to');
    await expectLayoutStored(howToDraftCode, 'how_to');

    // Step 1: everything but the safety notes, which sharp tools make required.
    await page.getByRole('combobox', { name: 'Difficulty' }).selectOption('easy');
    await page.getByRole('textbox', { name: 'Minutes' }).fill('25');
    await page.getByRole('button', { name: 'Add material' }).click();
    await page.getByRole('textbox', { name: 'Material', exact: true }).fill('whetstone');
    await page.getByRole('button', { name: 'Add tool' }).click();
    await page.getByRole('textbox', { name: 'Tool 1' }).fill('Towel');
    await page.getByRole('button', { name: 'Add step' }).click();
    await page.getByRole('textbox', { name: 'Step 1' }).fill('Soak the stone for ten minutes.');
    await page.getByRole('switch', { name: /Sharp or power tools/ }).click();

    // Step 2: refused, naming only the safety notes; then written and published.
    await publishNow(page);
    const missing = page.locator('#missing-parts');
    await expect(missing.getByRole('listitem')).toHaveText(['Safety notes']);
    await page.getByRole('textbox', { name: 'Safety notes' }).fill('Cut away from the hand.');
    await publishNow(page);
    await expect
      .poll(() => runSql(`select status from public.chapters where code = '${howToDraftCode}'`))
      .toBe('published');
    expect(publishedFields(howToDraftCode)).toMatchObject({
      difficulty: 'easy',
      total_minutes: 25,
      risky_work: true,
      safety_notes: 'Cut away from the hand.',
      materials: [{ item: 'whetstone' }],
      tools: ['Towel'],
    });
  });

  test('a reader scales, ticks, times and prints a recipe', async ({ browser }) => {
    const page = await openAs(browser, { email: cookbookReaderEmail, width: 390 });
    // The browser's print dialog can't be read by a test: count the calls instead.
    await page.addInitScript(() => {
      window.print = () => {
        document.documentElement.dataset.printed = 'yes';
      };
    });
    await openSettled(page, recipeAddress);
    const recipe = page.getByRole('group', { name: 'Recipe', exact: true });

    // Step 1: twice the servings is twice the amounts; Reset goes back to the recipe's own.
    const servings = recipe.getByRole('group', { name: 'Servings' });
    for (let press = 0; press < 4; press += 1) {
      await servings.getByRole('button', { name: 'More servings' }).click();
    }
    await expect(recipe.getByRole('button', { name: 'Got it: 24 plums' })).toBeVisible();
    await servings.getByRole('button', { name: 'Reset' }).click();

    // Step 2: a tick stays after a reload, on this device.
    const plums = recipe.getByRole('button', { name: 'Got it: 12 plums' });
    await plums.click();
    await expect(plums).toHaveAttribute('aria-pressed', 'true');
    await page.reload();
    await expect(plums).toHaveAttribute('aria-pressed', 'true');

    // Step 3: the step's timer starts and pauses.
    await recipe.getByRole('button', { name: 'Start 15 min' }).click();
    await recipe.getByRole('button', { name: /^Pause, .* left$/ }).click();
    await expect(recipe.getByRole('button', { name: /^Resume, .* left$/ })).toBeVisible();

    // Step 4: Print opens the browser's print dialog.
    await recipe.getByRole('button', { name: 'Print' }).click();
    await expect(page.locator('html')).toHaveAttribute('data-printed', 'yes');
  });

  test('the cook view goes step by step by keyboard and gives the focus back', async ({
    browser,
  }) => {
    const page = await openAs(browser, { email: cookbookReaderEmail });
    await openSettled(page, recipeAddress);
    await page.getByRole('button', { name: 'Open cook view' }).click();
    const cookView = page.getByRole('dialog', { name: 'Plum dumplings' });
    await expect(cookView).toContainText('Step 1 of 3');
    await page.keyboard.press('ArrowRight');
    await page.keyboard.press('ArrowRight');
    await expect(cookView).toContainText('Step 3 of 3');
    await expect(cookView.getByRole('button', { name: /15 min|left/ })).toBeVisible();
    // At the last step the arrow stays where it is.
    await page.keyboard.press('ArrowRight');
    await expect(cookView).toContainText('Step 3 of 3');
    await page.keyboard.press('Escape');
    await expect(cookView).toBeHidden();
    await expect(page.getByRole('button', { name: 'Open cook view' })).toBeFocused();
  });

  test('photos of the dish and of a step reach readers in their places', async ({ browser }) => {
    test.setTimeout(90_000);
    // Step 1: the writer adds the dish first, then the second step, each with its alt text.
    const writer = await openAs(browser, { email: cookbookWriterEmail });
    await openSettled(writer, editorAddress(recipeCode));
    await addPhoto(writer, 'Photo of the dish', 'Dumplings on a blue plate');
    // The focus is in the new photo's alt text, the next thing to check.
    await expect(writer.getByRole('textbox', { name: 'Alt text' })).toBeFocused();
    await addPhoto(writer, 'Step 2', 'Dough folded round a plum');
    await expect
      .poll(() =>
        runSql(`select draft_body from public.chapters where code = '${recipeCode}'`).match(
          /!\[[^\]]+\]\(picture:[0-9a-f-]{36}\)/g,
        ),
      )
      .toHaveLength(2);
    await expectNoOverlaps(writer, 'the recipe editor with photos');
    await expectLookRules(writer);
    const sheet = await openPublishSheet(writer);
    await sheet.getByRole('button', { name: 'Update chapter' }).click();
    await expect
      .poll(() => JSON.stringify(publishedFields(recipeCode)))
      .toContain('Dough folded round a plum');

    // Step 2: before a moderator looked, readers see that a picture is being checked.
    const reader = await openAs(browser, { email: cookbookReaderEmail, width: 390 });
    await openSettled(reader, recipeAddress);
    const recipe = reader.getByRole('group', { name: 'Recipe', exact: true });
    await expect(recipe.getByText('Picture being checked')).toHaveCount(2);

    // Step 3: once approved, the dish comes before the ingredients and the other in its step.
    expect(approveWaitingPictures(cookbookPicturesSql)).toBe('2');
    await openSettled(reader, recipeAddress);
    const dish = recipe.getByRole('img', { name: 'Dumplings on a blue plate' });
    const dishTop = (await dish.boundingBox())?.y ?? Infinity;
    const ingredients = await recipe.getByRole('heading', { name: 'Ingredients' }).boundingBox();
    expect(dishTop).toBeLessThan(ingredients?.y ?? 0);
    const secondStep = recipe.getByRole('listitem').filter({ hasText: 'Fold a piece of dough' });
    await expect(secondStep.getByRole('img', { name: 'Dough folded round a plum' })).toBeVisible();
    await expect(
      reader.getByRole('button', { name: 'Report the picture “Dumplings on a blue plate”' }),
    ).toBeVisible();

    // Step 4: the cook view shows the step's photo with its step, and only there.
    await reader.getByRole('button', { name: 'Open cook view' }).click();
    const cookView = reader.getByRole('dialog', { name: 'Plum dumplings' });
    await expect(cookView.getByRole('img')).toHaveCount(0);
    await cookView.press('ArrowRight');
    await expect(cookView.getByRole('img', { name: 'Dough folded round a plum' })).toBeVisible();
  });

  test('a reader ticks off a guide after meeting its safety notes', async ({ browser }) => {
    const page = await openAs(browser, { email: cookbookReaderEmail, width: 390 });
    await openSettled(page, howToAddress);
    const guide = page.getByRole('group', { name: 'How-to' });
    await expect(guide).toContainText('Wear eye protection');
    // The safety notes come before the steps, whatever the width.
    const safetyTop = await guide.getByRole('heading', { name: 'Safety notes' }).boundingBox();
    const stepsTop = await guide.getByRole('heading', { name: 'Steps' }).boundingBox();
    expect(safetyTop?.y ?? 0).toBeLessThan(stepsTop?.y ?? 0);
    const firstStep = guide.getByRole('button', { name: 'Done: step 1' });
    await firstStep.click();
    await expect(firstStep).toHaveAttribute('aria-pressed', 'true');
    await guide.getByRole('button', { name: 'Clear check marks' }).click();
    await expect(firstStep).toHaveAttribute('aria-pressed', 'false');
  });

  test('the story page lists and filters the recipes, and the shelf holds the book', async ({
    browser,
  }) => {
    const page = await openAs(browser, { email: cookbookReaderEmail });
    await openSettled(page, storyAddress);
    const contents = page.getByRole('region', { name: 'Recipes' });
    const row = contents.getByRole('row', { name: /Plum dumplings/ });
    await expect(row).toContainText('45 min');
    await expect(row).toContainText('Vegetarian');
    // Under 30 minutes: the 45-minute dumplings leave, the 20-minute pancakes stay.
    await contents.getByRole('button', { name: 'Under 30 min' }).click();
    await expect(row).toHaveCount(0);
    await expect(contents.getByRole('row', { name: /Pancakes/ })).toBeVisible();
    await openSettled(page, '/discover/all/cookbooks');
    await expect(page.getByRole('link', { name: new RegExp(cookbookTitle) }).first()).toBeVisible();
  });

  for (const variant of [
    { name: 'longer texts', language: 'en', pseudoLocale: true },
    { name: 'Romanian', language: 'ro', pseudoLocale: false },
  ] as const) {
    test(`every cookbook page fits from 320 to 1920 px, ${variant.name}`, async ({ browser }) => {
      test.setTimeout(240_000);
      const pages = [
        { email: cookbookReaderEmail, address: storyAddress },
        { email: cookbookReaderEmail, address: recipeAddress },
        { email: cookbookReaderEmail, address: howToAddress },
        { email: cookbookWriterEmail, address: editorAddress(recipeCode) },
        { email: cookbookWriterEmail, address: editorAddress(howToCode) },
      ];
      for (const email of [cookbookReaderEmail, cookbookWriterEmail]) {
        const page = await openAs(browser, { ...variant, email });
        for (const { address } of pages.filter((one) => one.email === email)) {
          await openSettled(page, address);
          for (const width of fitWidths) {
            await page.setViewportSize({ width, height: 900 });
            await test.step(`${address} at ${width} px`, () =>
              expectFits(page, `${address} at ${width} px`));
          }
        }
        await page.context().close();
      }
    });

    test(`the cook view fits from 320 to 1920 px, ${variant.name}`, async ({ browser }) => {
      const page = await openAs(browser, { ...variant, email: cookbookReaderEmail });
      await openSettled(page, recipeAddress);
      await cookViewButton(page).click();
      const cookView = page.getByRole('dialog');
      for (const width of fitWidths) {
        await page.setViewportSize({ width, height: 900 });
        const isTooWide = await cookView.evaluate((box) => box.scrollWidth > box.clientWidth);
        expect(isTooWide, `the cook view scrolls sideways at ${width} px`).toBe(false);
        await expectFits(page, `the cook view at ${width} px`);
      }
    });
  }

  for (const theme of ['light', 'night'] as const) {
    test(`the cookbook pages keep to the look rules, ${theme}`, async ({ browser }) => {
      test.setTimeout(120_000);
      const reader = await openAs(browser, { email: cookbookReaderEmail, theme });
      for (const address of [storyAddress, recipeAddress, howToAddress]) {
        await openSettled(reader, address);
        await test.step(address, () => expectLookRules(reader));
      }
      const writer = await openAs(browser, { email: cookbookWriterEmail, theme });
      for (const address of [editorAddress(recipeCode), editorAddress(howToCode)]) {
        await openSettled(writer, address);
        await test.step(address, () => expectLookRules(writer));
      }
    });
  }

  for (const [email, addresses] of [
    [cookbookReaderEmail, [recipeAddress, howToAddress]],
    [cookbookWriterEmail, [editorAddress(recipeCode), editorAddress(howToCode)]],
  ] as const) {
    test(`${addresses[0]} and ${addresses[1]} pass axe in every view`, async ({ browser }) => {
      test.setTimeout(240_000);
      const context = await browser.newContext();
      await signInTestMember(context, email);
      for (const view of everyView([...addresses])) {
        setCookbookMemberLanguage(email, view.language);
        const page = await context.newPage();
        await test.step(`${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, () =>
          checkScreen(page, view));
        await page.close();
      }
    });
  }
});
