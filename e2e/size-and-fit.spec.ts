/**
 * Size and fit: the main pages hold the longest words and names at every width (NEWLOOK-QA;
 * Robert's size and fit rules, 11 Dec 2026, "Checks the builder runs", items 1 to 6; CLAUDE.md
 * rule 21: nothing overlaps, cuts off or scrolls sideways).
 *
 * What it proves, on home, Read, search, a story page, the reader, the Library, Write, a profile
 * and Settings, signed in as a writer whose username, pen name, story title and chapter title are
 * as long as the database takes (e2e/support/longContent.ts):
 * - at 320, 390, 768, 1024, 1440 and 1920 px, with the long-word pseudo-locale (every interface
 *   text about 40% longer, src/lib/pseudo-locale.ts) and in Romanian:
 *   - the page never scrolls sideways (scrollWidth is at most the window's width);
 *   - no visible heading or control overlaps another (e2e/support/noOverlap.ts);
 *   - text the page cuts keeps its full text for screen readers, and nothing is clipped without
 *     a "…" (e2e/support/cutText.ts);
 *   - the story page's title shows whole: a page title is never cut;
 * - the same for a visitor on the public pages, with the pseudo-locale;
 * - the same at 200% zoom.
 *   How the zoom is emulated: when a person zooms a 1280 × 800 window to 200%, Chromium lays the
 *   page out in a 640 × 400 CSS-pixel viewport and draws every CSS pixel with two screen pixels
 *   (window.devicePixelRatio becomes 2, and the 600 to 767 px layout applies). A browser context
 *   with a 640 × 400 viewport and deviceScaleFactor 2 gives the page exactly that, so media
 *   queries, layout and text wrapping are what a zoomed reader sees. Playwright has no "zoom"
 *   switch, and CSS `zoom` on the page would not change the media queries, so it would not test
 *   the layout a zoomed reader really gets.
 * - the database takes a 200-character story title and chapter title (Robert, 11 Dec 2026). This
 *   test fails until a migration raises stories_title_length and chapters_draft_title_length to
 *   200; until then the layout checks use the longest title the database takes, and say so in the
 *   test's annotations.
 * Each view collects every problem it finds on every page and reports them together, so one run
 * lists everything that needs fixing.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';
import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { findCutTextProblems } from './support/cutText';
import {
  longChapterCodes,
  longestTitleAllowed,
  longHandle,
  longStorySlug,
  removeLongContent,
  seedLongContent,
  setLongWriterLanguage,
  signInLongWriter,
  titleLimitInDatabase,
  type LongContent,
} from './support/longContent';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';

/** The widths the rules name (size and fit rules, item 3). */
const widths = [320, 390, 768, 1024, 1440, 1920] as const;

/** The story and chapter with the long titles. */
const storyAddress = `/s/${longStorySlug}`;
const readerAddress = `${storyAddress}/${longChapterCodes[0]}`;

/** The public pages a visitor can open. */
const publicPages = [
  '/',
  '/discover',
  '/classics',
  '/search?q=Lighthouse',
  storyAddress,
  readerAddress,
  `/u/${longHandle}`,
  '/help',
];

/** The member pages: the public ones plus the writer's own. */
const memberPages = [
  ...publicPages,
  '/library',
  '/hub',
  '/write',
  '/write/new',
  '/plan/new-character?name=Ylva',
  // Says that there is nothing to pick while its switch is off; e2e/guess-game-members.spec.ts measures it on.
  `/write/s/${longStorySlug}/settings/guess-the-title`,
  '/settings',
];

/** One way of looking at the pages. */
interface View {
  width: number;
  height: number;
  /** 2 for the 200% zoom emulation (see the file header), 1 otherwise. */
  deviceScaleFactor: number;
  language: 'en' | 'ro';
  pseudoLocale: boolean;
  signedIn: boolean;
}

/** The long content the beforeAll put in the database. */
let longContent: LongContent;

/**
 * Opens a fresh browser context for one view and returns its page.
 *
 * @param browser - the test's browser
 * @param view - the width, zoom, language, pseudo-locale and who looks
 * @returns a page, not yet on any address
 */
async function openView(browser: Browser, view: View): Promise<Page> {
  // Step 1: the window, at the zoom asked for.
  const context = await browser.newContext({
    viewport: { width: view.width, height: view.height },
    deviceScaleFactor: view.deviceScaleFactor,
  });
  // Step 2: the writer signed in, with the account's language set, since it wins (S1-E1-04).
  if (view.signedIn) {
    setLongWriterLanguage(view.language);
    await signInLongWriter(context);
  }
  // Step 3: the browser's own language, the day theme and the pseudo-locale flag.
  await context.addInitScript(
    ([languageKey, language, themeKey, pseudoKey, pseudoOn]) => {
      localStorage.setItem(languageKey, language);
      localStorage.setItem(themeKey, 'light');
      if (pseudoOn) localStorage.setItem(pseudoKey, 'on');
      else localStorage.removeItem(pseudoKey);
    },
    [
      LANGUAGE_STORAGE_KEY,
      view.language,
      THEME_STORAGE_KEY,
      PSEUDO_LOCALE_STORAGE_KEY,
      view.pseudoLocale,
    ] as const,
  );
  const page = await context.newPage();
  // Without motion the page settles at once, so nothing is measured halfway through a fade.
  await page.emulateMedia({ reducedMotion: 'reduce' });
  return page;
}

/**
 * Opens an address and waits until its data is in and its loading shapes are gone.
 *
 * @param page - the page
 * @param address - the address
 */
async function openSettled(page: Page, address: string): Promise<void> {
  await page.goto(address);
  await expect(page.locator('main')).toBeVisible();
  await page.waitForLoadState('networkidle');
  await expect(page.getByTestId('page-placeholder')).toHaveCount(0, { timeout: 15_000 });
}

/**
 * Says what makes the page scroll sideways, if it does.
 *
 * @param page - the page, settled
 * @returns a line for the report, or null when the page fits the window
 */
async function sidewaysProblem(page: Page): Promise<string | null> {
  const { pageWidth, windowWidth } = await page.evaluate(() => ({
    pageWidth: document.documentElement.scrollWidth,
    windowWidth: window.innerWidth,
  }));
  if (pageWidth <= windowWidth) return null;
  return `scrolls sideways (${pageWidth} px in ${windowWidth} px): ${await elementsPastTheEdge(page)}`;
}

/**
 * Checks the story page's title is whole: never cut with "…", clamped or clipped (size and fit
 * rules: a page title steps down one style and wraps, never cut).
 *
 * @param page - the story page, settled
 * @returns a line for the report, or null when the whole title shows
 */
async function storyTitleProblem(page: Page): Promise<string | null> {
  const heading = page.getByRole('heading', { level: 1 }).first();
  const text = ((await heading.textContent()) ?? '').replace(/\s+/g, ' ').trim();
  if (text !== longContent.storyTitle) return `the story page's title reads "${text}"`;
  const isCut = await heading.evaluate((element) => {
    const style = getComputedStyle(element);
    const clamped = style.webkitLineClamp !== 'none' && style.webkitLineClamp !== '';
    // Overflow only cuts the title when the heading hides it: a tall font's accents reaching a
    // pixel past a tight line height still show (sideways scroll is checked on its own).
    const hides = (value: string) => value === 'hidden' || value === 'clip';
    const overflows =
      (hides(style.overflowX) || hides(style.overflowY)) &&
      (element.scrollWidth > element.clientWidth + 1 ||
        element.scrollHeight > element.clientHeight + 2);
    return style.textOverflow === 'ellipsis' || clamped || overflows;
  });
  return isCut ? "the story page's title is cut" : null;
}

/**
 * Runs every fit check on one address and returns what failed.
 *
 * @param page - the page in its view
 * @param address - the address to open
 * @returns one line per problem, each starting with the address
 */
async function problemsOn(page: Page, address: string): Promise<string[]> {
  await openSettled(page, address);
  const problems: string[] = [];
  const sideways = await sidewaysProblem(page);
  if (sideways !== null) problems.push(sideways);
  for (const pair of await findOverlaps(page)) problems.push(`overlap: ${pair}`);
  problems.push(...(await findCutTextProblems(page)));
  if (address === storyAddress) {
    const title = await storyTitleProblem(page);
    if (title !== null) problems.push(title);
  }
  return problems.map((problem) => `${address}: ${problem}`);
}

/**
 * Opens one view, runs the fit checks on each address and fails once with the whole list.
 *
 * @param browser - the test's browser
 * @param view - the view
 * @param addresses - the pages to check
 */
async function expectPagesFit(browser: Browser, view: View, addresses: string[]): Promise<void> {
  const page = await openView(browser, view);
  const problems: string[] = [];
  for (const address of addresses) {
    problems.push(...(await test.step(address, () => problemsOn(page, address))));
  }
  await page.context().close();
  expect(problems, 'pages that cut, clip, overlap or scroll sideways').toEqual([]);
}

/** Notes in the report when the titles are shorter than the 200 characters the rules allow. */
function noteTitleLength(): void {
  if (longContent.databaseTakesLongestTitle) return;
  test.info().annotations.push({
    type: 'long titles',
    description: `${longContent.titleLength} characters: the database does not take ${longestTitleAllowed} yet`,
  });
}

test.describe('size and fit (NEWLOOK-QA)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    longContent = seedLongContent();
  });
  test.afterAll(removeLongContent);

  test('the database takes a story title and a chapter title of 200 characters', () => {
    expect(titleLimitInDatabase('stories_title_length')).toBeGreaterThanOrEqual(
      longestTitleAllowed,
    );
    expect(titleLimitInDatabase('chapters_draft_title_length')).toBeGreaterThanOrEqual(
      longestTitleAllowed,
    );
  });

  const variants = [
    { name: 'with the long-word pseudo-locale', language: 'en', pseudoLocale: true },
    { name: 'in Romanian', language: 'ro', pseudoLocale: false },
  ] as const;

  for (const variant of variants) {
    for (const width of widths) {
      test(`the member pages fit at ${width} px ${variant.name}`, async ({ browser }) => {
        test.setTimeout(240_000);
        noteTitleLength();
        const view = { ...variant, width, height: 900, deviceScaleFactor: 1, signedIn: true };
        await expectPagesFit(browser, view, memberPages);
      });
    }

    test(`the member pages fit at 200% zoom ${variant.name}`, async ({ browser }) => {
      test.setTimeout(240_000);
      noteTitleLength();
      // A 1280 × 800 window at 200%: see the file header for why this is the zoom.
      const view = { ...variant, width: 640, height: 400, deviceScaleFactor: 2, signedIn: true };
      await expectPagesFit(browser, view, memberPages);
    });
  }

  for (const width of [320, 768, 1440]) {
    test(`the public pages fit a visitor at ${width} px with the pseudo-locale`, async ({
      browser,
    }) => {
      test.setTimeout(180_000);
      noteTitleLength();
      const view = {
        width,
        height: 900,
        deviceScaleFactor: 1,
        language: 'en',
        pseudoLocale: true,
        signedIn: false,
      } as const;
      await expectPagesFit(browser, view, publicPages);
    });
  }
});
