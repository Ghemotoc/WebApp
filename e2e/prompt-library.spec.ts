/**
 * The pages with writing prompts, in a real browser (S1-E11-129).
 *
 * What it proves:
 * - a visitor gets another prompt with one press: no reload, no new address, and it is read out;
 * - "Help me pick" asks what to write and about what, and gives a prompt of that topic;
 * - a topic shows 24 prompts, and "Show more" brings the rest and moves the focus to them;
 * - one prompt has its own page with its stories, and a story's tag leads there;
 * - an older name in the address, a link to an earlier prompt and a topic without prompts lead on;
 * - the prompts stand in the page's first HTML, before any script runs;
 * - the prompts come along with the page, without a second question to the database;
 * - by day and at night, on a phone and a computer, axe finds nothing serious;
 * - nothing is cut, overlaps or scrolls sideways, also with long words and at 200% zoom, and nothing
 *   jumps while the page loads.
 * Test data: some of the real prompts and one story (support/promptLibrary.ts), removed afterwards.
 * The page of the weekly prompts is in prompts-page.spec.ts.
 */
import type { Page } from '@playwright/test';

import { checkScreen } from './support/accessibility';
import { findCutTextProblems } from './support/cutText';
import { expectStillWhileLoading } from './support/layoutShift';
import { findOverlaps } from './support/noOverlap';
import { elementsPastTheEdge } from './support/pastTheEdge';
import {
  addStoryFromPrompt,
  naturePrompts,
  removePromptLibrary,
  seedPromptLibrary,
} from './support/promptLibrary';
import { expect, test } from './support/test';

import { PSEUDO_LOCALE_STORAGE_KEY } from '../src/lib/pseudo-locale';

/** The card at the top of the main page, and of one prompt's page. */
const cardOn = (page: Page) => page.getByRole('region', { name: 'Write about this' });

/** The address of a prompt's page, without the name: the page adds it. */
let withStory = '';
let withoutStory = '';

test.describe('the library of writing prompts', () => {
  test.use({ locale: 'en-GB' });
  test.beforeAll(() => {
    const [first, second] = seedPromptLibrary();
    if (first === undefined || second === undefined) throw new Error('The file has no prompts.');
    addStoryFromPrompt(first.number);
    withStory = `/prompts/${String(first.number)}`;
    withoutStory = `/prompts/${String(second.number)}`;
  });
  test.afterAll(removePromptLibrary);

  test('one press brings another prompt in place and reads it out', async ({ page }) => {
    await page.goto('/prompts');
    const card = cardOn(page);
    const name = card.getByRole('heading', { level: 2 });
    const before = await name.innerText();
    for (const press of ['first', 'second']) {
      await card.getByRole('button', { name: 'Surprise me' }).click();
      await expect(card.locator('[aria-live=polite]'), press).toHaveText(/^New prompt: .+/);
    }
    expect(before).not.toBe('');
    await expect(page).toHaveURL(/\/prompts$/);
    await expect(card.getByRole('link', { name: /^Start a / })).toHaveAttribute(
      'href',
      /^\/sign-up\?next=/,
    );
  });

  test('the prompt of the week stands under the card, with the way to the earlier ones', async ({
    page,
  }) => {
    await page.goto('/prompts');
    const week = page.getByRole('region', { name: 'The prompt of this week' });
    await expect(week.getByText('The late letter')).toBeVisible();
    await expect(week.getByText('Nobody has posted one yet, so you’d be the first.')).toBeVisible();
    await week.getByRole('link', { name: 'Earlier prompts' }).click();
    await expect(page).toHaveURL(/\/prompts\/earlier$/);
    await expect(page.getByRole('heading', { level: 2, name: 'The late letter' })).toBeVisible();
  });

  test('“Help me pick” asks two questions and gives a prompt of that topic', async ({ page }) => {
    await page.goto('/prompts');
    await page.getByRole('button', { name: 'Help me pick' }).click();
    const card = cardOn(page);
    await expect(
      card.getByRole('heading', { name: 'What are you in the mood for?' }),
    ).toBeFocused();
    await card.getByRole('button', { name: 'A poem' }).click();
    await expect(card.getByRole('heading', { name: 'What kind of poem?' })).toBeFocused();
    await card.getByRole('button', { name: 'Nature' }).click();
    await expect(card.getByRole('link', { name: /^Start a poem/ })).toBeVisible();
    await card.getByRole('button', { name: 'Start again' }).click();
    await expect(
      card.getByRole('heading', { name: 'What are you in the mood for?' }),
    ).toBeFocused();
  });

  test('a topic shows 24 prompts, and “Show more” moves the focus to the next one', async ({
    page,
  }) => {
    await page.goto('/prompts');
    await page.getByRole('link', { name: 'Poems', exact: true }).click();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Poem ideas');
    await page
      .getByRole('navigation', { name: 'Topics' })
      .getByRole('link', { name: 'Nature' })
      .click();
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Nature poem ideas');
    await expect(page).toHaveTitle(
      new RegExp(`^Nature poem ideas: ${String(naturePrompts)} to try`),
    );
    const names = page.getByRole('main').getByRole('listitem').getByRole('heading', { level: 2 });
    await expect(names).toHaveCount(24);
    await expect(page.getByText(`24 of ${String(naturePrompts)}`, { exact: true })).toBeVisible();
    const more = page.getByRole('button', { name: 'Show more' });
    await more.click();
    await expect(names).toHaveCount(naturePrompts);
    await expect(page.getByRole('main').getByRole('listitem').nth(24)).toBeFocused();
    await expect(more).toHaveCount(0);
  });

  test('a prompt has its page with its stories, and a story’s tag leads to it', async ({
    page,
  }) => {
    await page.goto(withStory);
    await expect(page).toHaveURL(new RegExp(`/prompts/[a-z0-9-]+-${withStory.split('/')[2]}$`));
    await page.getByRole('link', { name: /The moss knew first/ }).click();
    await page.getByRole('link', { name: /^Stories from the prompt “/ }).click();
    await expect(
      page.getByRole('heading', { level: 2, name: 'Written from this prompt' }),
    ).toBeVisible();
    await page.goto(withoutStory);
    await expect(
      page.getByText('Nobody has written from this one yet. Want to go first?'),
    ).toBeVisible();
    const before = page.url();
    await page.getByRole('button', { name: 'Surprise me' }).click();
    await expect(page).not.toHaveURL(before);
    await expect(page).toHaveURL(/\/prompts\/[a-z0-9-]+-\d+$/);
  });

  test('older addresses lead to the page of today', async ({ page }) => {
    await page.goto('/prompts#00000000-0000-4000-8000-000000000000');
    await expect(page).toHaveURL(/\/prompts\/earlier#00000000/);
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Stories from prompts');
    await page.goto('/prompts/stories/twists');
    await expect(page).toHaveURL(/\/prompts\/stories$/);
    await page.goto('/prompts/poems/zebras');
    await expect(page.getByRole('heading', { name: 'This page isn’t here' })).toBeVisible();
  });

  test('the first HTML holds the prompts, and a prompt without a story stays out of search', async ({
    request,
  }) => {
    const html = await (await request.get('/prompts/poems/nature')).text();
    expect(html.match(/<li>[^<]+: [^<]+<\/li>/g)).toHaveLength(naturePrompts);
    expect(html).toContain(`Nature poem ideas: ${String(naturePrompts)} to try`);
    const romanian = await (await request.get('/ro/prompts/poems/nature')).text();
    expect(romanian).toContain('hreflang="en"');
    const hidden = await request.get(withoutStory);
    expect(hidden.headers()['x-robots-tag']).toBe('noindex');
    const listed = await request.get(withStory);
    expect(listed.headers()['x-robots-tag']).toBeUndefined();
  });

  test('the pages draw their first screen without asking the database again', async ({ page }) => {
    const reads: string[] = [];
    page.on('request', (request) => {
      if (request.url().includes('/rest/v1/rpc/')) reads.push(request.url());
    });
    for (const address of ['/prompts', '/prompts/poems', '/ro/prompts/poems/nature', withStory]) {
      await page.goto(address, { waitUntil: 'networkidle' });
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    }
    expect(reads).toEqual([]);
  });

  for (const theme of ['light', 'night'] as const) {
    for (const width of [390, 1440] as const) {
      test(`everybody can use the pages at ${String(width)} px, ${theme}`, async ({ page }) => {
        for (const address of ['/prompts', '/prompts/poems/nature', withStory, withoutStory]) {
          await checkScreen(page, { address, width, theme, language: 'en' });
        }
      });
    }
  }

  for (const width of [390, 1440]) {
    test(`the page stays still while it loads at ${String(width)} px`, async ({ browser }) => {
      const context = await browser.newContext({
        viewport: { width, height: 900 },
        locale: 'en-GB',
      });
      await expectStillWhileLoading(await context.newPage(), '/prompts');
      await context.close();
    });
  }

  for (const [width, height, zoom] of [
    [320, 800, 1],
    [640, 400, 2],
    [768, 900, 1],
    [1024, 900, 1],
    [1440, 900, 1],
  ] as const) {
    test(`long words fit at ${String(width)} px, zoom ${String(zoom)}`, async ({ browser }) => {
      const context = await browser.newContext({
        viewport: { width, height },
        deviceScaleFactor: zoom,
        locale: 'en-GB',
        reducedMotion: 'reduce',
      });
      await context.addInitScript(
        (key) => localStorage.setItem(key, 'on'),
        PSEUDO_LOCALE_STORAGE_KEY,
      );
      const page = await context.newPage();
      for (const address of ['/prompts', '/prompts/poems/nature', withStory]) {
        await page.goto(address);
        await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
        await page.waitForLoadState('networkidle');
        const spill = await page.evaluate(
          () => document.documentElement.scrollWidth - window.innerWidth,
        );
        expect(spill, await elementsPastTheEdge(page)).toBeLessThanOrEqual(0);
        expect([...(await findOverlaps(page)), ...(await findCutTextProblems(page))]).toEqual([]);
      }
      await context.close();
    });
  }
});
