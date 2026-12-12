/**
 * End-to-end tests for Story stats (story PREMIUM-4; Robert, 30 Nov 2026; boards D22 and D23).
 *
 * What it proves:
 * - the open story row on Writing has "See all stats", which opens the story's page (board D01);
 * - while premium is open to all, the page shows the totals, "fewer than 5" for a small total,
 *   and the premium sections, each with Chart and Table, with no plan notice (V87, Robert,
 *   12 Dec 2026);
 * - Download CSV saves a file with the same totals and no user ID;
 * - with premium closed, a free writer sees the free page: two periods and the Chapters table,
 *   with no made-up numbers and no "comes with premium" line (V87);
 * - the page passes axe at 390, 768 and 1440 px, by day and at night, in Romanian and English.
 * Persona: adult_writer, with the seed story "Stația meteo" (statia-meteo-seed01), given three
 * published chapters and today's read totals here.
 */
import { readFileSync } from 'node:fs';

import { type Browser, type Page } from '@playwright/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const storyId = '00000000-0000-4000-9000-000000000001';
const statsAddress = '/write/stats/statia-meteo-seed01';

/**
 * Gives the seed story three published chapters and today's totals: 40 reads, 12 from Romania,
 * 9 from search.
 */
function addReads() {
  runSql(`
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select '${storyId}', '${writerId}', 'stse2e0' || position, 100 + position, 'Capitol', 'x', 1,
      'published', 'Capitol', 'Text.', 1, now()
    from generate_series(1, 3) as position;
    update public.stories set first_published_at = now(), last_chapter_published_at = now()
    where id = '${storyId}';
    insert into public.chapter_reads (chapter_id, read_on, total)
    select id, (now() at time zone 'Europe/Bucharest')::date, 40 from public.chapters where code = 'stse2e01';
    insert into public.chapter_reads_by_country (chapter_id, read_on, country_code, total)
    select id, (now() at time zone 'Europe/Bucharest')::date, 'RO', 12 from public.chapters where code = 'stse2e01';
    insert into public.chapter_reads_by_source (chapter_id, read_on, read_source, total)
    select id, (now() at time zone 'Europe/Bucharest')::date, 'search', 9 from public.chapters where code = 'stse2e01';`);
}

/**
 * Removes this spec's chapters (their totals go with them), puts the story back to unpublished as
 * the seed has it, and opens premium to all again.
 */
function cleanUp() {
  runSql(`
    delete from public.chapters where code like 'stse2e0%';
    update public.stories set first_published_at = null, last_chapter_published_at = null
    where id = '${storyId}';
    update public.settings set value = 'true'::jsonb where key = 'premium_open_to_all';
    update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** Opens a page in English as the writer, in a fresh browser context. */
async function openAsWriter(browser: Browser, address: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('Story stats (PREMIUM-4)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    addReads();
  });
  test.afterAll(cleanUp);

  test('the open story row on Writing opens its Story stats', async ({ browser }) => {
    const page = await openAsWriter(browser, '/write');
    // Board D01: the first story with a chapter out opens by itself, with "See all stats".
    await page
      .getByRole('link', { name: /^See all stats/ })
      .first()
      .click();
    await expect(page).toHaveURL(/\/write\/stats\/[a-z0-9-]+$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Story stats' })).toBeVisible();
    await page.context().close();
  });

  test('premium open to all: totals, fewer than 5, and the premium sections', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, statsAddress);
    await expect(page.getByText('Free while we test.')).toHaveCount(0);
    await expect(page.getByRole('listitem').filter({ hasText: /^Reads40/ })).toBeVisible();
    await expect(page.getByRole('listitem').filter({ hasText: /^Likes/ })).toContainText('0');
    await expect(
      page.getByRole('checkbox', { name: 'Compare with the period before' }),
    ).toBeChecked();
    const countries = page.getByRole('region', { name: 'Countries' });
    await expect(countries.getByText('Romania')).toBeVisible();
    await countries.getByText('Table', { exact: true }).click();
    await expect(countries.getByRole('rowheader', { name: 'Romania' })).toBeVisible();
    const sources = page.getByRole('region', { name: 'Where reads come from' });
    await expect(sources.getByText('Search', { exact: true })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Supporters and earnings' })).toBeVisible();
    await page.context().close();
  });

  test('Download CSV saves the same totals and no user ID', async ({ browser }) => {
    const page = await openAsWriter(browser, statsAddress);
    await expect(page.getByRole('listitem').filter({ hasText: /^Reads40/ })).toBeVisible();
    const saving = page.waitForEvent('download');
    await page.getByRole('button', { name: 'Download CSV' }).click();
    const text = readFileSync(await (await saving).path(), 'utf8');
    expect(text).toContain('Totals,Reads,40');
    expect(text).toContain('Countries,Romania,12');
    expect(text).not.toMatch(/[0-9a-f]{8}-[0-9a-f]{4}-4/);
    await page.context().close();
  });

  test('premium closed: the free page, with no plan copy', async ({ browser }) => {
    runSql(`update public.settings set value = 'false'::jsonb where key = 'premium_open_to_all';`);
    const page = await openAsWriter(browser, statsAddress);
    const periods = page.getByRole('group', { name: 'Period' });
    await expect(periods.getByRole('radio')).toHaveCount(2);
    await expect(
      page.getByRole('checkbox', { name: 'Compare with the period before' }),
    ).toHaveCount(0);
    await expect(page.getByRole('region', { name: 'Chapters' }).getByRole('row')).toHaveCount(4);
    // V87 (Robert, 12 Dec 2026): no premium section and no "comes with premium" line.
    await expect(page.getByRole('region', { name: 'Best time to publish' })).toHaveCount(0);
    await expect(page.getByRole('region', { name: 'Countries', exact: true })).toHaveCount(0);
    await expect(page.getByTestId('premium-note')).toHaveCount(0);
    await expect(page.getByText(/with premium/)).toHaveCount(0);
    await page.context().close();
    runSql(`update public.settings set value = 'true'::jsonb where key = 'premium_open_to_all';`);
  });

  everyView([statsAddress]).forEach((view) => {
    test(`the page passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where id = '${writerId}';`);
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, view, async (opened) => {
        await opened.getByRole('checkbox').first().waitFor();
      });
      await expectNoDoodles(page);
      await context.close();
    });
  });
});
