/**
 * A landing page in a language besides Romanian and English, in a real browser (story S1-E18-21).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - staff pick the language that stands beside English, see how many texts it misses and publish the
 *   page with it unfinished; its visitors read the whole English page until then;
 * - once every text is there, a Danish visitor reads Danish, and so do search engines, at an address
 *   of its own;
 * - English and Romanian visitors read what they read before.
 * The editor's own accessibility and size checks are in landing-pages.spec.ts.
 * Test data: a page ending in "-lang-e2e" and Danish opened; both are put back afterwards.
 */
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const slug = 'poems-lang-e2e';

/** Takes the test page away. */
const removePageSql = `
  delete from public.landing_page_versions where page_id in (select id from public.landing_pages where slug = '${slug}');
  delete from public.landing_pages where slug = '${slug}';`;

test.describe('a landing page in another language (S1-E18-21)', () => {
  test.describe.configure({ mode: 'serial' });
  let statusBefore = 'closed';
  let adminLocale = 'ro';
  test.beforeAll(() => {
    statusBefore = runSql(`select status from public.languages where code = 'da'`).trim();
    adminLocale = runSql(`select locale from public.profiles where handle = 'admin'`).trim();
    runSql(`
      update public.languages set status = 'open' where code = 'da';
      update public.profiles set locale = 'en' where handle = 'admin';
      ${removePageSql}
      with page as (
        insert into public.landing_pages (slug, page_type) values ('${slug}', 'information') returning id
      )
      insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
      select id, '{"theme": "sage", "blocks": [
        {"id": "h", "kind": "hero", "ro": {"title": "Săptămâna poeziei", "intro": "Un poem pe zi."},
         "en": {"title": "Poetry week", "intro": "A poem a day."}},
        {"id": "t", "kind": "text", "ro": {"heading": "Cum merge", "body": "Scrii și publici."},
         "en": {"heading": "How it works", "body": "Write and publish."}}
      ]}'::jsonb, 'published', public.romania_today(), now() from page;`);
  });
  test.afterAll(() => {
    runSql(`
      ${removePageSql}
      update public.languages set status = '${statusBefore}' where code = 'da';
      update public.profiles set locale = '${adminLocale}' where handle = 'admin';`);
  });

  test('staff write Danish beside English; visitors read it once it is finished', async ({
    browser,
    request,
  }) => {
    const context = await browser.newContext({ locale: 'en-US' });
    await useSessionInBrowser(context, (await signInPersona('admin')).session);
    const page = await context.newPage();
    const pageId = runSql(`select id from public.landing_pages where slug = '${slug}'`).trim();
    await page.goto(`/staff/website/landing-pages?page=${pageId}`);
    // Step 1: Romanian stands beside English at first; Danish has every text still to write.
    await expect(page.getByText('Every text is here in Română.')).toBeVisible();
    await page.getByLabel('Language beside English').selectOption('da');
    await expect(page.getByText('4 texts are missing in Dansk.')).toBeVisible();
    await expect(page.locator('#landing-b0-ro-title')).toHaveCount(0);
    // Step 2: one block in Danish; the page still publishes, and Danish visitors read English.
    await page.locator('#landing-b0-da-title').fill('Digtuge');
    await page.locator('#landing-b0-da-intro').fill('Et digt om dagen.');
    await expect(page.getByText('2 texts are missing in Dansk.')).toBeVisible();
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText(/Published\. The page shows this version from/)).toBeVisible();
    const unfinished = await (await request.get(`/da/c/${slug}`)).text();
    expect(unfinished).toContain('<html lang="en">');
    expect(unfinished).toContain('<h1>Poetry week</h1>');
    expect(unfinished).not.toContain('hreflang="da"');
    // Step 3: the last two texts, and Danish has its own page.
    await page.getByRole('button', { name: 'Edit Block 2: Text', exact: true }).click();
    await page.locator('#landing-b1-da-heading').fill('Sådan gør du');
    await page.locator('#landing-b1-da-body').fill('Skriv og udgiv.');
    await expect(page.getByText('Every text is here in Dansk.')).toBeVisible();
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect
      .poll(async () => (await request.get(`/da/c/${slug}`)).text())
      .toContain('<h1>Digtuge</h1>');
  });

  test('each visitor and each search engine gets their own language', async ({
    browser,
    request,
  }) => {
    const danish = await (await request.get(`/da/c/${slug}`)).text();
    expect(danish).toContain('<html lang="da">');
    expect(danish).toMatch(new RegExp(`<link rel="canonical" href="http://[^"]+/da/c/${slug}">`));
    expect(danish).toMatch(new RegExp(`hreflang="da" href="http://[^"]+/da/c/${slug}"`));
    for (const [locale, path, title] of [
      ['da-DK', `/da/c/${slug}`, 'Digtuge'],
      ['en-US', `/c/${slug}`, 'Poetry week'],
      ['ro-RO', `/ro/c/${slug}`, 'Săptămâna poeziei'],
    ] as const) {
      const visitor = await (await browser.newContext({ locale })).newPage();
      await visitor.goto(path);
      await expect(visitor.getByRole('heading', { level: 1 })).toHaveText(title);
      await visitor.context().close();
    }
  });
});
