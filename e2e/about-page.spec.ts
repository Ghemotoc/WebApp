/**
 * The About us page's moving parts in a real browser (ABOUT-5 to ABOUT-5e; Robert, 22 Dec 2026,
 * 20:26 to 20:45 UTC; board v10).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - every cover on the hero's wall opens its story, the second copy that makes the drift endless
 *   included, and the keyboard meets each story once;
 * - a cover is named by the words drawn on it;
 * - the journey's stops open by themselves, one after the other, and stay open;
 * - jumping past the journey and coming back shows every stop open;
 * - scrolling through it a second time plays it again;
 * - the words below the journey keep their place while passed stops open;
 * - with less motion asked for, nothing opens on its own;
 * - every word on the three value photos is white, the photo credits too (axe can't measure words
 *   on a picture);
 * - "Questions or ideas?" has its button at the right edge from 600 px and under the words below;
 * - a number at 0 has no card, and the other cards fill their rows (S1-E5-47);
 * - the live numbers close the page, fit at every width with long country names, by day and at
 *   night, pass axe, and are left out when they can't be read (S1-E5-15).
 * The page passing axe at every width is in footer-pages.spec.ts.
 * Test data: the page the migrations seed; the wall's stories are answered by the test, because
 * the seed has no published story. Nothing is written.
 */
import { type Locator, type Page } from '@playwright/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expect, test } from './support/test';

/** How many stories the test's wall has: two in each of its three columns. */
const wallStoryCount = 6;

/** The wall's stories, as about_cover_wall() answers them. */
const wallCards = Array.from({ length: wallStoryCount }, (_, number) => ({
  id: `00000000-0000-4000-9576-00000000010${number}`,
  slug: `wall-story-${number}`,
  title: `Wall story ${number}`,
  blurb: '',
  writer: { handle: 'inkwolf', display_name: 'Ink Wolf', rank: null, classic_author: null },
  category_slug: 'fantasy',
  language_code: 'en',
  completion_status: 'ongoing',
  rating: 'all_ages',
  cover: { kind: 'automatic', design: null, background: null, accent: null },
  chapter_count: 1,
  last_chapter_published_at: null,
}));

/**
 * Opens the About us page in English, with the test's covers on the wall.
 *
 * @param page - the browser page
 */
async function openAbout(page: Page): Promise<void> {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.route('**/rest/v1/rpc/about_cover_wall*', (route) =>
    route.fulfill({ json: wallCards }),
  );
  await page.goto('/c/about');
  await expect(page.getByRole('heading', { level: 1 })).toHaveText(/tangled\.$/);
  // The parts below the hero load after it; wait for the journey, which most tests count.
  await expect(page.locator('[data-journey-dot]').first()).toBeVisible();
}

/** The journey's section. */
const journeyOf = (page: Page): Locator =>
  page.locator('section').filter({ has: page.locator('[data-journey-dot]') });

/** The journey's stops that are open now. */
const openStops = (page: Page): Locator => journeyOf(page).locator('button[aria-expanded="true"]');

/** Every stop that can open (the open end has no button). */
const everyStop = (page: Page): Locator => journeyOf(page).locator('button[aria-expanded]');

/**
 * Scrolls slowly from the top of the page to below the journey, as a reader does.
 *
 * @param page - the browser page
 */
async function readThroughJourney(page: Page): Promise<void> {
  const journey = await journeyOf(page).boundingBox();
  if (journey === null) throw new Error('The journey is not on the page.');
  const scrolled = await page.evaluate(() => window.scrollY);
  // Start with the journey just under the screen.
  await page.evaluate((top) => window.scrollTo(0, top), scrolled + journey.y - 900);
  // Each stop in turn, waiting for it to open before going on.
  const stopCount = await everyStop(page).count();
  for (let position = 0; position < stopCount; position += 1) {
    const stop = everyStop(page).nth(position);
    // Words still unfolding above push the stop down, so scroll to it again until it opens.
    await expect(async () => {
      await stop.evaluate((button) => {
        const middle = button.getBoundingClientRect().top + window.scrollY;
        window.scrollTo(0, middle - window.innerHeight * 0.5);
      });
      await expect(stop).toHaveAttribute('aria-expanded', 'true', { timeout: 1000 });
    }).toPass();
  }
}

test.describe('the About us cover wall', () => {
  test('every cover opens its story, and the keyboard meets each story once', async ({ page }) => {
    await openAbout(page);
    const wall = page.getByRole('navigation', { name: /^Stories/ });
    const covers = wall.locator('a');
    // The drift shows every story twice; both are links to it.
    await expect(covers).toHaveCount(wallStoryCount * 2);
    const addresses = await covers.evaluateAll((links) =>
      links.map((link) => link.getAttribute('href')),
    );
    for (const card of wallCards) {
      expect(addresses.filter((address) => address === `/s/${card.slug}`)).toHaveLength(2);
    }
    // Screen readers and the keyboard skip the second copy.
    await expect(wall.getByRole('link')).toHaveCount(wallStoryCount);
    await expect(wall.locator('[aria-hidden="true"] a:not([tabindex="-1"])')).toHaveCount(0);
  });

  test('a cover is named by the words drawn on it', async ({ page }) => {
    // S1-E11-86: "Wall story 0 by Ink Wolf" is not what the cover shows (WCAG 2.5.3).
    await openAbout(page);
    const wall = page.getByRole('navigation', { name: /^Stories/ });
    const cover = wall.getByRole('link', { name: 'Wall story 0 Ink Wolf', exact: true });
    await expect(cover).toHaveAttribute('href', '/s/wall-story-0');
    await expect(cover).toHaveText(/^Wall story 0\s*Ink Wolf$/);
  });

  test('a cover of the second copy opens its story on a click', async ({ page }) => {
    await openAbout(page);
    const wall = page.getByRole('navigation', { name: /^Stories/ });
    await wall.getByRole('button', { name: 'Pause' }).click();
    // Bring the column's second copy into the wall's window, as the drift does.
    await wall
      .locator('.about-wall-track')
      .first()
      .evaluate((track) => {
        track.getAnimations().forEach((animation) => {
          animation.currentTime = Number(animation.effect?.getTiming().duration) * 0.99;
        });
      });
    const copy = wall
      .locator('.about-wall-track')
      .first()
      .locator('[aria-hidden="true"] a')
      .first();
    const address = await copy.getAttribute('href');
    await copy.click();
    await expect(page).toHaveURL(new RegExp(`${address}$`));
  });
});

test.describe('the About us journey', () => {
  test.use({ viewport: { width: 1440, height: 900 } });

  test('stops open one after the other as the reader scrolls, and stay open', async ({ page }) => {
    await openAbout(page);
    // Only age 14 is open at the start.
    await expect(openStops(page)).toHaveCount(1);
    await readThroughJourney(page);
    await expect(openStops(page)).toHaveCount(await everyStop(page).count());
  });

  test('jumping past the journey and coming back shows every stop open', async ({ page }) => {
    await openAbout(page);
    await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
    await expect(openStops(page)).toHaveCount(await everyStop(page).count());
    await journeyOf(page).scrollIntoViewIfNeeded();
    await expect(openStops(page)).toHaveCount(await everyStop(page).count());
  });

  test('the journey plays again on a second visit', async ({ page }) => {
    await openAbout(page);
    await readThroughJourney(page);
    await page.evaluate(() => window.scrollTo(0, 0));
    await expect(openStops(page)).toHaveCount(1);
    await readThroughJourney(page);
    await expect(openStops(page)).toHaveCount(await everyStop(page).count());
  });

  test('the words below the journey keep their place while passed stops open', async ({ page }) => {
    await openAbout(page);
    // Jump so the contact box is on the screen and the journey is above it, and read where the
    // box sits in the same moment, before the journey has had a frame to open its stops.
    const contact = page.getByRole('heading', { name: 'Questions or ideas?' });
    const before = await contact.evaluate((heading) => {
      heading.scrollIntoView({ block: 'center', behavior: 'instant' });
      return heading.getBoundingClientRect().top;
    });
    await expect(openStops(page)).toHaveCount(await everyStop(page).count());
    const after = await contact.evaluate((heading) => heading.getBoundingClientRect().top);
    expect(Math.abs(after - before)).toBeLessThanOrEqual(2);
  });

  test('a stop the reader closes stays closed, and the next ones still open', async ({ page }) => {
    await openAbout(page);
    await readThroughJourney(page);
    await everyStop(page).nth(1).click();
    await expect(everyStop(page).nth(1)).toHaveAttribute('aria-expanded', 'false');
    await page.mouse.wheel(0, 200);
    await expect(openStops(page)).toHaveCount((await everyStop(page).count()) - 1);
  });

  test('nothing opens on its own when less motion is asked for', async ({ page }) => {
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await openAbout(page);
    await journeyOf(page).scrollIntoViewIfNeeded();
    await page.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
    await page.waitForTimeout(500);
    await expect(openStops(page)).toHaveCount(1);
  });
});

test('every word on the value photos is white by day and at night', async ({ page }) => {
  await openAbout(page);
  const valueCards = page.locator('li').filter({ has: page.locator('[data-value-fade]') });
  await expect(valueCards).toHaveCount(3);
  for (const theme of ['light', 'night']) {
    await page.evaluate(([key, value]) => localStorage.setItem(key, value), [
      THEME_STORAGE_KEY,
      theme,
    ] as const);
    await page.reload();
    await expect(valueCards).toHaveCount(3);
    const colours = await valueCards
      .locator('h3, p')
      .evaluateAll((words) => words.map((word) => getComputedStyle(word).color));
    expect(colours).toEqual(Array.from({ length: 9 }, () => 'rgb(255, 255, 255)'));
  }
});

test.describe('the About us contact box', () => {
  for (const { width, isBeside } of [
    { width: 390, isBeside: false },
    { width: 768, isBeside: true },
    { width: 1440, isBeside: true },
  ]) {
    test(`the button sits ${isBeside ? 'at the right of' : 'under'} the words at ${width} px`, async ({
      page,
    }) => {
      await page.setViewportSize({ width, height: 900 });
      await openAbout(page);
      const heading = page.getByRole('heading', { name: 'Questions or ideas?' });
      const box = page.getByRole('main').locator('section').filter({ has: heading }).last();
      const button = box.getByRole('link', { name: 'Contact us' });
      const [boxPlace, headingPlace, buttonPlace] = await Promise.all([
        box.boundingBox(),
        heading.boundingBox(),
        button.boundingBox(),
      ]);
      if (boxPlace === null || headingPlace === null || buttonPlace === null) {
        throw new Error('The contact box is not on the page.');
      }
      if (!isBeside) {
        expect(buttonPlace.y).toBeGreaterThan(headingPlace.y + headingPlace.height);
        return;
      }
      // At the box's right edge, inside its padding, and level with the middle of the box.
      const roomAtTheRight = boxPlace.x + boxPlace.width - (buttonPlace.x + buttonPlace.width);
      expect(roomAtTheRight).toBeLessThanOrEqual(42);
      const buttonMiddle = buttonPlace.y + buttonPlace.height / 2;
      expect(Math.abs(buttonMiddle - (boxPlace.y + boxPlace.height / 2))).toBeLessThanOrEqual(2);
    });
  }
});

/** The live numbers as about_page_numbers() answers them, with two long country names. */
const liveNumbers = {
  members: 1312,
  countries: [
    { country: 'US', members: 640 },
    { country: 'DO', members: 210 },
    { country: 'GB', members: 85 },
    { country: 'RO', members: 40 },
    { country: 'SE', members: 5 },
  ],
  member_works: 12040,
  languages: 131,
  classic_authors: 9700,
  classic_works: 24150,
};

test.describe('the About us numbers', () => {
  /** The section with the live numbers. */
  const numbersOf = (page: Page): Locator => page.getByRole('region', { name: /in numbers$/ });

  for (const width of [320, 390, 768, 1440]) {
    for (const theme of ['light', 'night'] as const) {
      test(`they close the page and fit at ${width} px, ${theme}`, async ({ page }) => {
        await page.route('**/rest/v1/rpc/about_page_numbers*', (route) =>
          route.fulfill({ json: liveNumbers }),
        );
        await checkScreen(page, { address: '/c/about', width, theme, language: 'en' }, async () => {
          await numbersOf(page).scrollIntoViewIfNeeded();
        });
        // The section stands after "Questions or ideas?", the last block that staff write.
        const contact = page.getByRole('heading', { name: 'Questions or ideas?' });
        const [contactPlace, numbersPlace] = await Promise.all([
          contact.boundingBox(),
          numbersOf(page).boundingBox(),
        ]);
        expect(numbersPlace?.y ?? 0).toBeGreaterThan(contactPlace?.y ?? Infinity);
        // No number, name or label is wider than its place.
        const tooWide = await numbersOf(page)
          .locator('li, b, h3, span:not(.sr-only)')
          .evaluateAll((parts) =>
            parts
              .filter((part) => part.scrollWidth > part.clientWidth + 1 && part.clientWidth > 0)
              .map((part) => part.textContent),
          );
        expect(tooWide).toEqual([]);
      });
    }
  }

  /** Numbers of which some are 0, with the cards that stay. */
  const partlyEmpty = [
    { zeros: { countries: [], member_works: 0 }, cardCount: 4 },
    {
      zeros: { countries: [], member_works: 0, languages: 0, classic_authors: 0 },
      cardCount: 2,
    },
    {
      zeros: { members: 0, countries: [], member_works: 0, languages: 0, classic_authors: 0 },
      cardCount: 1,
    },
  ];
  const casesByWidth = [320, 768, 1440].flatMap((width) =>
    partlyEmpty.map((numbers) => ({ width, ...numbers })),
  );
  for (const { width, zeros, cardCount } of casesByWidth) {
    test(`a 0 has no card and ${cardCount} cards leave no hole at ${width} px (S1-E5-47)`, async ({
      page,
    }) => {
      await page.route('**/rest/v1/rpc/about_page_numbers*', (route) =>
        route.fulfill({ json: { ...liveNumbers, ...zeros } }),
      );
      await page.setViewportSize({ width, height: 900 });
      await openAbout(page);
      const cards = numbersOf(page).locator('ul > li');
      await expect(cards).toHaveCount(cardCount);
      await expect(numbersOf(page).getByText('works by members')).toHaveCount(0);
      // The last card of every row ends at the right edge of the list.
      const rights = await cards.evaluateAll((items) => {
        const rows = new Map<number, number>();
        for (const item of items) {
          const place = item.getBoundingClientRect();
          rows.set(
            Math.round(place.top),
            Math.max(rows.get(Math.round(place.top)) ?? 0, place.right),
          );
        }
        const edge = items[0]?.parentElement?.getBoundingClientRect().right ?? 0;
        return [...rows.values()].map((right) => Math.round(edge - right));
      });
      expect(rights.every((room) => room === 0)).toBe(true);
    });
  }

  test('they are left out when they can’t be read', async ({ page }) => {
    await page.route('**/rest/v1/rpc/about_page_numbers*', (route) =>
      route.fulfill({ status: 500, json: { message: 'No connection' } }),
    );
    await openAbout(page);
    await expect(page.getByRole('heading', { name: 'Questions or ideas?' })).toBeVisible();
    await expect(numbersOf(page)).toHaveCount(0);
  });
});
