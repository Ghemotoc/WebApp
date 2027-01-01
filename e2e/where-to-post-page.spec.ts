/**
 * The page "Where to post your writing online" at /c/where-to-post-your-writing in a real browser
 * (S1-E20-22; migration …_s1_e20_22_where_to_post_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - every button and link goes where it says, and Write and the Help page on who can read a story
 *   link to the page;
 * - the Write menu, the footer and the Writers' hub lead to it;
 * - on a phone the cards and the facts fold into rows, the first one open, and open by keyboard;
 * - the card with a writer's choice works by mouse and keyboard, and its line says who can read
 *   the story then (S1-E20-26);
 * - the first HTML holds the title, the description and every text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en, and nothing overlaps or leaves the screen at 320 px in German.
 * Test data: none of its own; the page comes from the migration. The spec changes one thing: the
 * language of adult_writer's account, back to Romanian as the seed has it.
 */
import { THEME_STORAGE_KEY } from '../src/lib/theme';
import writing from '../src/locales/en/writing.json' with { type: 'json' };

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const address = '/c/where-to-post-your-writing';

test.describe('the page on where to post', () => {
  test.beforeEach(async ({ page }) => {
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('the Write menu, the footer and the hub lead to the page', async ({ page, browser }) => {
    // Step 1: a visitor's menu and footer.
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/prompts');
    const topBar = page.getByRole('banner');
    await topBar.getByRole('button', { name: 'Write', exact: true }).click();
    await topBar.getByRole('menuitem', { name: 'Where to post', exact: true }).click();
    await expect(page).toHaveURL(new RegExp(`${address}$`));
    const inFooter = page.getByRole('contentinfo').getByRole('link', { name: 'Where to post' });
    await expect(inFooter).toHaveAttribute('href', address);
    // Step 2: a member finds it under the calls for submissions on the hub.
    // The account's language is set here, because an earlier spec may have left it in English.
    runSql("update public.profiles set locale = 'ro' where handle = 'adult_writer';");
    const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const hub = await context.newPage();
    await hub.goto('/hub');
    // The member's account is in Romanian, so the words are too.
    await expect(hub.getByRole('main').getByRole('link', { name: 'Unde publici' })).toHaveAttribute(
      'href',
      address,
    );
    await context.close();
  });

  test('the buttons and links go where they say', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto(address);
    const main = page.getByRole('main');
    // Step 1: a visitor joins first, and lands in the editor after that.
    const buttons = main.getByRole('link', { name: 'Start a story' });
    await expect(buttons).toHaveCount(2);
    await expect(buttons.first()).toHaveAttribute('href', '/sign-up?next=%2Fwrite%2Fnew');
    // Step 2: the links of the three cards.
    const links = {
      'Feedback swap': '/forums/feedback-swap',
      'Giving and getting feedback': '/guides/edit-and-share/giving-and-getting-feedback',
      'Poetry swaps': '/forums/poetry-swaps',
      Plays: '/c/plays',
    };
    for (const [name, href] of Object.entries(links)) {
      await expect(main.getByRole('link', { name, exact: true })).toHaveAttribute('href', href);
    }
    // Step 3: each of them opens a page that exists.
    for (const href of Object.values(links)) {
      await page.goto(href);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
      await expect(page.getByText('Page not found')).toHaveCount(0);
    }
  });

  test('Write and the Help page on who can read a story link to it', async ({ page }) => {
    await page.goto('/c/write');
    await expect(
      page.getByRole('main').getByRole('link', { name: /^Where to post your writing online/ }),
    ).toHaveAttribute('href', address);
    await page.goto('/help/how-to-choose-who-reads');
    await expect(
      page.getByRole('main').getByRole('link', { name: 'Four things to check before you post' }),
    ).toHaveAttribute('href', address);
  });

  test('on a phone the cards and the facts open one by one, by keyboard too', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(address);
    // The first row of a titled list is open, so a reader sees what the others hold.
    await expect(page.getByText('Look for the word “exclusive”.')).toBeVisible();
    await expect(page.getByText('You do. Our permission to show it')).toBeVisible();
    const aunt = page.getByText('You don’t want your aunt to find the draft');
    await expect(aunt).toBeHidden();
    await page.locator('summary', { hasText: 'Who can open it?' }).focus();
    await page.keyboard.press('Enter');
    await expect(aunt).toBeVisible();
    // The three colored cards start closed, and their links come with their words.
    const plays = page.getByRole('main').getByRole('link', { name: 'Plays', exact: true });
    await expect(plays).toBeHidden();
    await page.locator('summary', { hasText: 'Where can I post a play?' }).click();
    await expect(plays).toBeVisible();
  });

  test('the three choices work by mouse and by keyboard, and say who can read the story', async ({
    page,
  }) => {
    await page.goto(address);
    const choices = page.getByRole('radiogroup', { name: 'Who can read it' });
    await expect(choices.getByRole('radio', { name: 'Public' })).toBeChecked();
    await expect(page.getByText('Found in Read, search, tags and on the profile.')).toBeVisible();
    // Step 1: a press changes the line below.
    await choices.getByRole('radio', { name: 'Unlisted' }).click();
    await expect(choices).toHaveAccessibleDescription(writing.visibility.hints.unlisted);
    // Step 2: the arrow keys do the same, and the focus goes with the choice.
    await page.keyboard.press('ArrowRight');
    await expect(choices.getByRole('radio', { name: 'Private' })).toBeFocused();
    await expect(choices).toHaveAccessibleDescription(writing.visibility.hints.private);
  });

  test('the first HTML holds every text in the language of its address', async ({ request }) => {
    const html = await (await request.get(`/ro${address}`)).text();
    expect(html).toContain('Unde îți publici textele online: 4 lucruri de verificat</title>');
    expect(html).toContain('Patru lucruri de verificat înainte să publici');
    expect(html).toContain('Publică primul capitol diseară');
    expect(html).toContain('href="/forums/poetry-swaps"');
    expect(html).toContain('hreflang="en"');
    expect(html).not.toContain('{{');
  });

  test('it keeps the look rules by day and at night, and fits a narrow phone in German', async ({
    page,
  }) => {
    await page.goto(address);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expectNoDoodles(page);
    await expectLookRules(page);
    await page.evaluate((key) => localStorage.setItem(key, 'night'), THEME_STORAGE_KEY);
    await page.reload();
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expectLookRules(page);
    await page.setViewportSize({ width: 320, height: 800 });
    await page.goto(`/de${address}`);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expectNoOverlaps(page, 'the page in German at 320 px');
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth),
    ).toBeLessThanOrEqual(0);
  });

  for (const view of everyView([address])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});
