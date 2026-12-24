/**
 * The campaign page of a writing prompt at /c/retell-the-wonderful-wizard-of-oz in a real browser
 * (S1-E11-101 and S1-E11-109; migrations …_s1_e11_101_oz_page.sql and
 * …_s1_e11_109_oz_page_names_the_book.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - before its first day the page isn't there; from that day it shows;
 * - a visitor who joins from it is sent to the Writers' hub after setup, and the guide link works
 *   in both languages;
 * - the title is there once, and no text shows Markdown signs;
 * - the first HTML holds the Romanian texts at the Romanian address;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: the migration's page. The spec moves its first day to today, or to tomorrow, and puts
 * it back afterwards.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

const pageAddress = '/c/retell-the-wonderful-wizard-of-oz';

/** Moves the page's first day; `firstDay` is an SQL date. */
function showFrom(firstDay: string) {
  runSql(`update public.landing_page_versions set show_from = ${firstDay}
    where page_id = (select id from public.landing_pages where slug = 'retell-the-wonderful-wizard-of-oz');`);
}

test.describe('the page about The Wonderful Wizard of Oz', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => showFrom('public.romania_today()'));
  test.afterAll(() => showFrom("date '2027-01-04'"));
  test.beforeEach(async ({ page }) => {
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('a visitor reads the prompt, and joining leads to the Writers’ hub', async ({ page }) => {
    await page.goto(pageAddress);
    await expect(
      page.getByRole('heading', {
        level: 1,
        name: 'Retell The Wonderful Wizard of Oz in your own world',
      }),
    ).toHaveText('Retell The Wonderful Wizard of Oz in your own world');
    const main = page.getByRole('main');
    // The main button is in the hero, under the steps and in the last band.
    const joinLinks = main.getByRole('link', { name: 'Join free' });
    await expect(joinLinks).toHaveCount(3);
    for (const joinLink of await joinLinks.all()) {
      await expect(joinLink).toHaveAttribute('href', '/sign-up?next=%2Fhub');
    }
    await expect(main.getByRole('link', { name: 'How to start a story' })).toHaveAttribute(
      'href',
      '/guides/start/how-to-start-a-story',
    );
    // Markdown that a block doesn't read would show its brackets.
    await expect(main).not.toContainText('](');
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the Romanian address answers in Romanian', async ({ page, request }) => {
    const html = await (await request.get(`/ro${pageAddress}`)).text();
    expect(html).toContain('Repovestește Vrăjitorul din Oz în lumea ta');
    expect(html).toContain('Ce parte din Oz ai păstra?');
    // This browser chose Romanian: a remembered English choice would open the English page.
    await page.addInitScript((key) => localStorage.setItem(key, 'ro'), LANGUAGE_STORAGE_KEY);
    await page.goto(`/ro${pageAddress}`);
    await expect(
      page.getByRole('main').getByRole('link', { name: 'Cum începi o poveste' }),
    ).toHaveAttribute('href', '/ro/guides/start/how-to-start-a-story');
  });

  for (const view of everyView([pageAddress])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }

  test('the page waits for its first day', async ({ page }) => {
    showFrom('public.romania_today() + 1');
    await page.goto(pageAddress);
    await expect(page.getByText('Retell The Wonderful Wizard of Oz')).toHaveCount(0);
  });
});
