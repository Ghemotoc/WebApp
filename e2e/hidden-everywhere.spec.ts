/**
 * A book that is hidden in every country, in a real browser (S1-E5-50).
 *
 * What it proves:
 * - its address, its chapter's address and a shared link in another language answer exactly as an
 *   address where no story ever was: noindex, and no title, description, picture or structured data
 *   of the book, also when the country isn't known;
 * - the page says in plain words that the story isn't available;
 * - search, the writer's profile and the sitemap don't have it;
 * - the library of a member who saved it still opens, without the book;
 * - its writer still opens it;
 * - when one country is open again, the page is back;
 * - the page has no serious axe issue on a phone, at night.
 * The rules themselves are in supabase/tests/database/736-hidden-everywhere.test.sql.
 * Test data: the seed's adult_writer and teacher, and one chapter that this spec adds to the seed
 * story "Stația meteo". Everything is put back afterwards.
 */
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const writerId = '00000000-0000-4000-8000-000000000001';
const readerId = '00000000-0000-4000-8000-000000000007';
const storyAddress = '/s/statia-meteo-seed01';
const chapterAddress = `${storyAddress}/everywhr`;
const title = 'Stația meteo';

/** Hides the story in the countries of a SQL list, and refreshes the copy that the lists read. */
function hideIn(countries: string) {
  runSql(`update public.stories set hidden_in_countries = ${countries} where id = '${storyId}';
    select public.refresh_story_row_entries();
    select public.refresh_sitemap_rows();`);
}

/** Puts back what this spec changed. */
function cleanUp() {
  runSql(`delete from public.library_entries where story_id = '${storyId}' and user_id = '${readerId}';
    delete from public.chapters where code = 'everywhr';
    update public.stories set first_published_at = null, last_chapter_published_at = null
    where id = '${storyId}';`);
  hideIn(`'{}'`);
}

test.describe('a book hidden in every country (S1-E5-50)', () => {
  test.describe.configure({ mode: 'serial' });
  test.use({ locale: 'en-GB' });

  test.beforeAll(() => {
    cleanUp();
    runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
        word_count, status, published_title, published_body, published_word_count, first_published_at)
      values ('${storyId}', '${writerId}', 'everywhr', 93, 'Releu', 'x', 4, 'published', 'Releu',
        'Releul tace peste munți.', 4, now());
      update public.stories set first_published_at = now()
        where id = '${storyId}' and first_published_at is null;
      insert into public.library_entries (user_id, story_id, shelf)
        values ('${readerId}', '${storyId}', 'saved') on conflict do nothing;`);
    hideIn('public.site_country_codes()');
  });
  test.afterAll(cleanUp);

  for (const address of [storyAddress, chapterAddress, `${storyAddress}?lang=ro`]) {
    test(`the answer for ${address} is the one for a story that never was`, async ({ request }) => {
      const headers = { 'User-Agent': 'WhatsApp/2.23', Accept: 'text/html' };
      const answer = await request.get(address, { headers });
      const neverWas = await request.get(
        address.replace('statia-meteo-seed01', 'never-was-seed99'),
        {
          headers,
        },
      );
      const html = await answer.text();
      expect(answer.status()).toBe(neverWas.status());
      expect(html.replaceAll('statia-meteo-seed01', 'never-was-seed99')).toBe(
        await neverWas.text(),
      );
      expect(html).toContain('<meta name="robots" content="noindex">');
      expect(html).not.toContain(title);
      expect(html).not.toContain('Releu');
      expect(html).not.toContain('"@type":"Book"');
      expect(html).not.toMatch(/og:image" content="[^"]*statia-meteo/);
    });
  }

  test('a visitor reads that the story is not available', async ({ page }) => {
    await page.goto(storyAddress);
    await expect(page.getByRole('heading', { name: 'This story isn’t available' })).toBeVisible();
    await expect(page.getByText(title)).toHaveCount(0);
    await page.goto(chapterAddress);
    await expect(page.getByRole('heading', { name: /isn’t available/ })).toBeVisible();
    await expect(page.getByText('Releul tace')).toHaveCount(0);
  });

  test('search, the writer’s profile and the sitemap do not have it', async ({ page, request }) => {
    await page.goto('/search?q=meteo');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForLoadState('networkidle');
    await expect(page.locator(`a[href*="${storyAddress}"]`)).toHaveCount(0);
    await page.goto('/u/adult_writer');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForLoadState('networkidle');
    await expect(page.locator(`a[href*="${storyAddress}"]`)).toHaveCount(0);
    expect(await (await request.get('/sitemap.xml')).text()).not.toContain(storyAddress);
    expect(
      runSql(`select count(*) from public.sitemap_rows where path like '${storyAddress}%'`),
    ).toBe('0');
  });

  test('the library of a member who saved it opens without it', async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const page = await context.newPage();
    await page.goto('/library');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await page.waitForLoadState('networkidle');
    await expect(page.getByText(title)).toHaveCount(0);
    await expect(page.getByRole('alert')).toHaveCount(0);
    await context.close();
  });

  test('its writer still opens it', async ({ browser }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    await page.goto(storyAddress);
    await expect(page.getByRole('heading', { name: title, level: 1 })).toBeVisible();
    await context.close();
  });

  test('no serious axe issue on the page at 390 px, night', async ({ page }) => {
    await checkScreen(page, { address: storyAddress, width: 390, theme: 'night', language: 'en' });
    await expect(page.getByRole('heading', { name: 'This story isn’t available' })).toBeVisible();
  });

  test('with one country open again, the page is back', async ({ page, request }) => {
    hideIn(`array_remove(public.site_country_codes(), 'RO')`);
    expect(await (await request.get(storyAddress)).text()).toContain(title);
    await page.goto(storyAddress);
    await expect(page.getByRole('heading', { name: title, level: 1 })).toBeVisible();
  });
});
