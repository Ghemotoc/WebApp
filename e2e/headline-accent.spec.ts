/**
 * The italic raspberry words of the big headlines (story S1-E20-29): Home, About, Log in and Join.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - in ten languages and at five widths the words are italic, with more room between the letters
 *   and no joined letters, and nothing runs off the page;
 * - Home's three sentences keep one line each, and no bubble on Join covers the title;
 * - when the italic letters arrive late, no headline changes its height, so nothing under it moves.
 * Test data: the published website texts; the nine released languages are closed again afterwards.
 */
import { type Browser, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { closeReleasedLanguages, openReleasedLanguages } from './support/releasedLanguages';
import { expect, test } from './support/test';

const languages = ['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
const widths = [320, 390, 768, 1024, 1440];
const pages = ['/', '/c/about', '/sign-in', '/sign-up'];

/** What one headline looks like at one width. */
interface Headline {
  /** The raspberry words, "" when the page drew none. */
  words: string;
  style: string;
  ligatures: string;
  /** Extra room between the letters, as a part of the letter size. */
  room: number;
  height: number;
  /** How many lines of text the headline takes. */
  lines: number;
  runsOff: boolean;
  /** Whether a word is cut in two because its line is too narrow. */
  hasBrokenWord: boolean;
  /** Whether a speech bubble (Join only) touches a line of the title. */
  isCovered: boolean;
}

/**
 * Opens a page as a visitor in one language.
 *
 * @param browser - the test's browser
 * @param address - one of `pages`
 * @param language - the interface language
 * @param isItalicLate - true to keep the italic letters from arriving
 * @returns the page, with its headline showing
 */
async function open(
  browser: Browser,
  address: string,
  language: string,
  isItalicLate = false,
): Promise<Page> {
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await context.addInitScript(
    ([key, code]) => localStorage.setItem(key ?? '', code ?? ''),
    [LANGUAGE_STORAGE_KEY, language],
  );
  const page = await context.newPage();
  if (isItalicLate) await page.route(/literata-.*-italic/, (route) => route.abort());
  // Home and About carry the language in their address (LANG-1); the joining pages don't.
  const isJoining = address.startsWith('/sign');
  await page.goto(language === 'en' || isJoining ? address : `/${language}${address}`);
  await expect(page.locator('html')).toHaveAttribute('lang', language);
  await expect(page.locator('h1 .headline-accent')).toBeVisible();
  // About's wall of covers takes its place beside the title once its books are here.
  await page.waitForLoadState('networkidle');
  return page;
}

/**
 * Measures the headline at one width, once its letters have arrived.
 *
 * @param page - an open page
 * @param width - the window width
 * @returns the measurements
 */
async function measure(page: Page, width: number): Promise<Headline> {
  await page.setViewportSize({ width, height: 1000 });
  return page.evaluate(async () => {
    await document.fonts.ready;
    // Two frames: Join places its bubbles again after the size changed.
    await new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)));
    const title = document.querySelector('h1') as HTMLElement;
    const accent = title.querySelector('.headline-accent') as HTMLElement;
    const look = getComputedStyle(accent);
    const range = document.createRange();
    range.selectNodeContents(title);
    const words = Array.from(range.getClientRects()).filter((box) => box.width > 1);
    const bubbles = Array.from(document.querySelectorAll('[data-join-bubbles="floating"] p'));
    const height = title.getBoundingClientRect().height;
    const lineHeight = Number.parseFloat(getComputedStyle(title).lineHeight);
    // A line's text box is taller than its letters; a fifth at each end is empty.
    const isTouched = (bubble: DOMRect) =>
      words.some(
        (word) =>
          word.left < bubble.right &&
          bubble.left < word.right &&
          word.top + word.height / 5 < bubble.bottom &&
          bubble.top < word.bottom - word.height / 5,
      );
    // A word stands on one line; its pieces on two lines mean that it was cut.
    const isCut = (node: Node, found: RegExpMatchArray) => {
      const word = document.createRange();
      word.setStart(node, found.index ?? 0);
      word.setEnd(node, (found.index ?? 0) + found[0].length);
      return new Set(Array.from(word.getClientRects(), (box) => Math.round(box.top))).size > 1;
    };
    const texts = Array.from(title.querySelectorAll('*'), (part) => Array.from(part.childNodes))
      .flat()
      .concat(Array.from(title.childNodes))
      .filter((node) => node.nodeType === Node.TEXT_NODE);
    return {
      // Under 600 px the joining pages keep their title for screen readers only, 1 px wide.
      hasBrokenWord:
        title.clientWidth > 1 &&
        texts.some((node) =>
          Array.from((node.textContent ?? '').matchAll(/[^\s-]+/g)).some((found) =>
            isCut(node, found),
          ),
        ),
      words: accent.textContent ?? '',
      style: look.fontStyle,
      ligatures: look.fontVariantLigatures,
      room: Number.parseFloat(look.letterSpacing) / Number.parseFloat(look.fontSize),
      height: Math.round(height),
      lines: Math.round(height / lineHeight),
      runsOff: document.documentElement.scrollWidth > window.innerWidth,
      isCovered: bubbles.some((bubble) => isTouched(bubble.getBoundingClientRect())),
    };
  });
}

test.describe('the italic raspberry words of the big headlines (S1-E20-29)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(openReleasedLanguages);
  test.afterAll(closeReleasedLanguages);

  for (const address of pages) {
    test(`${address} has them in ten languages at every width`, async ({ browser }) => {
      test.slow();
      for (const language of languages) {
        const page = await open(browser, address, language);
        for (const width of widths) {
          const where = `${language} at ${width} px`;
          const headline = await measure(page, width);
          expect(headline.words.trim(), where).not.toBe('');
          expect(headline, where).toMatchObject({
            style: 'italic',
            ligatures: 'none',
            runsOff: false,
            hasBrokenWord: false,
            isCovered: false,
          });
          expect(headline.room, where).toBeCloseTo(0.03, 3);
          if (address === '/') expect(headline.lines, where).toBe(3);
        }
        await page.context().close();
      }
    });
  }

  test('no headline moves when the italic letters arrive late', async ({ browser }) => {
    test.slow();
    for (const address of pages) {
      // German and Portuguese have the widest raspberry lines on Home.
      for (const language of ['en', 'ro', 'de', 'pt']) {
        const early = await open(browser, address, language);
        const late = await open(browser, address, language, true);
        for (const width of [320, 390, 1440]) {
          const before = await measure(late, width);
          const after = await measure(early, width);
          expect(before.height, `${address}, ${language} at ${width} px`).toBe(after.height);
        }
        await early.context().close();
        await late.context().close();
      }
    }
  });
});
