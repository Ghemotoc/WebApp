/**
 * The chapter reader's speed, size and zoom (story S1-E4-01b; S1-E4-01 criteria).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request. It runs against the production
 * build that `vite preview` serves (playwright.config.ts), as decided on 23 Oct 2026 (Q12:
 * emulation on the production build).
 * What it proves:
 * - "Given a mid-range Android phone on 4G, when a chapter opens, then the text is readable within
 *   2 seconds" (a proposal): a cold load at phone size, with the CPU 4 times slower and Chrome's
 *   "Fast 4G" network (9 Mbit/s down, 1.5 Mbit/s up, 60 ms), shows the first paragraph in under
 *   2,000 ms (2,500 ms on CI for now, until the reader is trimmed; Robert, 24 Nov 2026). The median of five loads counts, so one or two slow loads on a busy machine don't
 *   decide (a median of three let two slow loads on a busy CI runner fail it at 2,213 ms, 24 Nov 2026).
 * - The reader stays small: a cold chapter load downloads under READER_SCRIPT_BUDGET_KB of script
 *   before compression (QA-6), so a later change can't quietly make chapters slow.
 * - 200% zoom (WCAG 1.4.4 and 1.4.10): a 1280 × 800 window at 200% is a 640 px wide page with
 *   twice the pixel density; nothing scrolls sideways and no text runs past the edge.
 * Test data: one long chapter on adult_writer's seed story; removed after.
 */
import { type Browser, type BrowserContext } from '@playwright/test';
import { expect, test } from './support/test';

import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const chapterAddress = '/s/statia-meteo-seed01/perfread';

/**
 * The budget for the first paragraph, in milliseconds (S1-E4-01, a proposal). The goal is 2,000;
 * on CI's shared runners the limit is 2,500 for now, while the reader's load is trimmed back
 * under 2,000 (Robert, 24 Nov 2026, "2.5 s on CI for now, then trim"). A local run keeps 2,000.
 */
const FIRST_PARAGRAPH_GOAL_MS = 2000;
const FIRST_PARAGRAPH_BUDGET_MS = process.env.CI ? 2500 : FIRST_PARAGRAPH_GOAL_MS;

/**
 * The most script, in KB before compression, a cold chapter load may download (QA-6, finding S4).
 * Until QA-6 this test measured what the reader added to the home page's download; QA-6 made the
 * home page lighter, so that difference grew without the reader getting any heavier. The whole
 * cold download is what a reader on a phone waits for, so that is what is budgeted now. The
 * compressed sizes are budgeted too, by `npm run bundle:check` (scripts/check-bundle-size.ts).
 * Measured after QA-6: about 1,242 KB in 45 files (324 KB compressed); the budget leaves room.
 * GAPS-6 (10 Nov 2026): the load had crept to 1,300 KB as texts were added; the chapter editor's
 * texts (21 KB) no longer travel with every first page, which brought it back to about 1,280 KB.
 * MOTION-1 (13 Nov 2026): the "Less motion" switch took it to 1,302 KB; the texts of Settings ›
 * Appearance (2 KB) now load with that section only (src/locales/<language>/appearance.json).
 * CLASS-POINTS (13 Nov 2026): class points took it to 1,300.1 KB; the texts of Settings › Ways to
 * log in (4 KB) now load with that section only (src/locales/<language>/loginMethods.json).
 * TRANSLATE-1 (16 Nov 2026): a story's languages took it to 1,314 KB. The "Read in" switch and
 * its texts now load only for a story in several languages (LazyReadInSwitch, editions.json), and
 * the parental consent screens' texts (13 KB) load with those screens only (parentConsent.json;
 * the notice under the top bar keeps its lines in account.json).
 * WIDE-1 (29 Nov 2026): the side panel took it to 1,300.4 KB. The side column and the Side panel
 * button now load only on windows wide enough to draw them (LazyReaderSideColumn,
 * LazySidePanelControl, gone since NEWLOOK-5b with the button), and the Reading settings
 * panel's texts load with the panel (readingSettings.json; Aa's name and the panel's title stay
 * in reading.json).
 * PREMIUM-2a (30 Nov 2026): the series line and routes took it to 1,301 KB. The Manage chapters
 * texts (5 KB) now load with those screens only (manageChapters.json,
 * src/features/writing/registerManageChaptersTranslations.ts).
 * PREMIUM-2c (30 Nov 2026): the "a book joins a series" route took it to 1,300.2 KB. The Canva
 * cover texts (3 KB) now load with those screens only (canva.json,
 * src/features/canva/registerCanvaTranslations.ts).
 * FOOTER-SEO-1 (22 Dec 2026): the work's credit under the chapter title and in the tab added 1.4 KB,
 * so the words only a shared link's visitor sees moved to sharedLink.json, loaded with those screens.
 * SPEED-3 (23 Dec 2026): one language's text a visit, and lists without the files every page has
 * (server/entry-preloads.ts), took it to 1,305 KB, the early list of files (/start-files.js) included.
 * DEPS (1 Dec 2026): the react-router security update (8.4.0 to 8.5.3, two high advisories) took
 * it to 1,305 KB. Robert raised the budget to 1,320 KB so the fix could merge, with a follow-up to
 * trim the reader and bring it back to 1,300 KB (decision card in the Builder thread, 1 Dec 2026).
 */
const READER_SCRIPT_BUDGET_KB = 1320;

/** Chrome DevTools' "Fast 4G" profile, in the units the DevTools protocol takes. */
const fast4g = {
  offline: false,
  latency: 60,
  downloadThroughput: (9000 * 1024) / 8,
  uploadThroughput: (1500 * 1024) / 8,
};

/** A published chapter of about 2,000 words. */
function seedChapter() {
  cleanUp();
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    values ('${storyId}', '00000000-0000-4000-8000-000000000001', 'perfread', 1, 'Caietele bunicii',
      'x', 2000, 'published', 'Caietele bunicii',
      repeat('Bunica notează vremea în fiecare dimineață, cu creionul. ' || chr(10) || chr(10), 200),
      2000, now());`);
}

/** Removes the chapter. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
}

/** A fresh, signed-in browser at phone size: no cache, nothing loaded yet. */
async function coldReader(browser: Browser): Promise<BrowserContext> {
  const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
  await useSessionInBrowser(context, (await signInPersona('teacher')).session);
  return context;
}

/** Where the page notes when the first paragraph was painted (see markFirstParagraph). */
type TimedWindow = Window & { firstParagraphPaintedAt?: number };

/**
 * Runs inside the page before any of its own scripts: watches for the first paragraph of chapter
 * text and notes performance.now() on the next frame after it appears, which is when it is painted.
 * Timing it inside the page leaves out the test's own polling and round trips, which on a busy
 * machine with the CPU slowed 4 times added a few hundred milliseconds and made the result flaky
 * (PEOPLE-1: it failed on main too).
 */
function markFirstParagraph() {
  const timedWindow = window as TimedWindow;
  const observer = new MutationObserver(() => {
    if (document.querySelector('.tmc-chapter-text p') === null) return;
    observer.disconnect();
    requestAnimationFrame(() => {
      timedWindow.firstParagraphPaintedAt = performance.now();
    });
  });
  observer.observe(document, { childList: true, subtree: true });
}

/**
 * Opens the chapter on a throttled phone and times the first paragraph.
 *
 * @returns milliseconds from the start of the navigation to the first paragraph being painted
 */
async function timeFirstParagraph(browser: Browser): Promise<number> {
  const context = await coldReader(browser);
  await context.addInitScript(markFirstParagraph);
  const page = await context.newPage();
  const devTools = await context.newCDPSession(page);
  await devTools.send('Network.enable');
  await devTools.send('Network.emulateNetworkConditions', fast4g);
  await devTools.send('Emulation.setCPUThrottlingRate', { rate: 4 });
  await page.goto(chapterAddress);
  await page.locator('.tmc-chapter-text p').first().waitFor({ state: 'visible' });
  // performance.now() counts from the start of this page's navigation.
  const handle = await page.waitForFunction(() => (window as TimedWindow).firstParagraphPaintedAt);
  const milliseconds = (await handle.jsonValue()) ?? Number.POSITIVE_INFINITY;
  await context.close();
  return milliseconds;
}

/**
 * The scripts a cold load of an address downloads, with their sizes.
 *
 * @returns a map from file name to KB before compression
 */
async function scriptsLoadedBy(browser: Browser, address: string): Promise<Map<string, number>> {
  const context = await coldReader(browser);
  const page = await context.newPage();
  const scripts = new Map<string, number>();
  page.on('response', async (response) => {
    if (response.request().resourceType() !== 'script') return;
    const body = await response.body().catch(() => Buffer.alloc(0));
    scripts.set(new URL(response.url()).pathname, body.length / 1024);
  });
  await page.goto(address);
  await page.waitForLoadState('networkidle');
  await context.close();
  return scripts;
}

test.describe('chapter reader: speed, size and zoom (S1-E4-01b)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedChapter);
  test.afterAll(cleanUp);

  test('a throttled phone shows the first paragraph within 2 seconds of a cold load', async ({
    browser,
  }) => {
    test.setTimeout(120_000);
    const loads: number[] = [];
    // Five cold loads; the middle one counts, so up to two slow loads on a busy runner don't decide.
    for (let attempt = 0; attempt < 5; attempt += 1) {
      loads.push(await timeFirstParagraph(browser));
    }
    loads.sort((first, second) => first - second);
    const median = loads[2] ?? Number.POSITIVE_INFINITY;
    test.info().annotations.push({
      type: 'first paragraph',
      description: `${loads.map(Math.round).join(', ')} ms (median ${Math.round(median)} ms)`,
    });
    expect(median).toBeLessThan(FIRST_PARAGRAPH_BUDGET_MS);
  });

  test('a cold chapter load downloads under 1,320 KB of script, before compression', async ({
    browser,
  }) => {
    const reader = await scriptsLoadedBy(browser, chapterAddress);
    const totalKb = [...reader.values()].reduce((total, size) => total + size, 0);
    const largest = [...reader].sort((first, second) => second[1] - first[1]).slice(0, 5);
    test.info().annotations.push({
      type: 'reader scripts',
      description: `${totalKb.toFixed(1)} KB in ${reader.size} files; largest: ${largest
        .map(([path, size]) => `${path} ${size.toFixed(1)} KB`)
        .join('; ')}`,
    });
    expect(totalKb).toBeLessThan(READER_SCRIPT_BUDGET_KB);
  });

  test('at 200% zoom nothing scrolls sideways and no text runs past the edge', async ({
    browser,
  }) => {
    // A 1280 × 800 window at 200%: the page lays out at 640 px with two device pixels per CSS pixel.
    const context = await browser.newContext({
      viewport: { width: 640, height: 400 },
      deviceScaleFactor: 2,
    });
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const page = await context.newPage();
    await page.goto(chapterAddress);
    await expect(page.locator('.tmc-chapter-text p').first()).toBeVisible();
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
      640,
    );
    const overflowing = await page.evaluate(() =>
      Array.from(document.querySelectorAll('h1, p, a, button, nav, li'))
        .filter((element) => element.getBoundingClientRect().right > window.innerWidth + 0.5)
        .map((element) => element.textContent?.slice(0, 40) ?? element.tagName),
    );
    expect(overflowing).toEqual([]);
    await context.close();
  });
});
