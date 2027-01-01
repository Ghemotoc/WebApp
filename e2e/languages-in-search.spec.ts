/**
 * What search engines get when staff open a language (story S1-E18-02), read as they read it: the
 * first HTML and the sitemap, before any JavaScript runs.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - while Danish is closed its addresses lead to the plain ones and nothing names them;
 * - once it is open, Discover, a genre list, a legal page and Help have a Danish address, the
 *   English pages and the sitemap name it, and a genre has its Danish name;
 * - a legal page and a Help page read in Danish at their Danish address (S1-E18-07);
 * - a page not yet written in Danish shows the English words and names the English address;
 * - in a Danish browser the Danish address stays once the app starts.
 * Test data: opens Danish and hides one Danish Help page for one test, and puts both back.
 */
import { runSql } from './support/database';
import { expect, test } from './support/test';

/** Opens or closes Danish, then rebuilds the sitemap's copy, as the database does every hour (SITEMAP-1). */
function setDanish(status: 'open' | 'closed') {
  runSql(`
    update public.languages set status = '${status}' where code = 'da';
    select public.refresh_sitemap_rows();`);
}

/**
 * Hides or shows the Danish Help page "Getting started", so Danish lacks a page for one test. The page
 * can have several published versions and only one draft, so their first day moves ten years ahead
 * and back.
 */
function setDanishHelpPage(state: 'hidden' | 'shown') {
  const isHidden = `show_from > public.romania_today() + 1000`;
  runSql(`update public.cms_versions
    set show_from = show_from ${state === 'hidden' ? '+' : '-'} 3650
    where content_kind = 'help_page' and entry_key = 'getting-started' and language_code = 'da'
      and status = 'published' and ${state === 'hidden' ? 'not' : ''} (${isHidden});`);
}

test.describe('a language in search (S1-E18-02)', () => {
  test.describe.configure({ mode: 'serial' });

  let statusBefore = 'closed';
  test.beforeAll(() => {
    statusBefore = runSql(`select status from public.languages where code = 'da'`).trim();
  });
  test.afterAll(() => {
    setDanishHelpPage('shown');
    setDanish(statusBefore === 'open' ? 'open' : 'closed');
  });

  test('a closed language has no pages, and nothing names it', async ({ request }) => {
    const danish = await request.get('/da/discover/g/romance?sort=new', { maxRedirects: 0 });
    expect(danish.status()).toBe(302);
    expect(danish.headers().location).toBe('/discover/g/romance?sort=new');
    expect(await (await request.get('/discover')).text()).not.toContain('hreflang="da"');
    expect(await (await request.get('/sitemaps/1.xml')).text()).not.toContain('/da/discover');
  });

  test('an open language has pages of its own, named by the others', async ({ request }) => {
    setDanish('open');
    const english = await (await request.get('/discover')).text();
    expect(english).toMatch(/hreflang="da" href="http:\/\/[^"]+\/da\/discover"/);
    const genre = await (await request.get('/da/discover/g/romance')).text();
    expect(genre).toContain('<html lang="da">');
    expect(genre).toMatch(/<link rel="canonical" href="http:\/\/[^"]+\/da\/discover\/g\/romance">/);
    expect(genre).toContain('Romantik');
    const sitemap = await (await request.get('/sitemaps/1.xml')).text();
    expect(sitemap).toContain('/da/discover</loc>');
    expect(sitemap).toContain('/da/help</loc>');
  });

  test('a page with Danish words reads in Danish at its own address', async ({ request }) => {
    for (const path of ['/legal/terms', '/help/getting-started']) {
      const html = await (await request.get(`/da${path}`)).text();
      expect(html).toContain('<html lang="da">');
      expect(html).toMatch(new RegExp(`<link rel="canonical" href="http://[^"/]+/da${path}">`));
    }
  });

  test('a page without Danish words names the English address', async ({ request }) => {
    setDanishHelpPage('hidden');
    const html = await (await request.get('/da/help/getting-started')).text();
    expect(html).toContain('<html lang="en">');
    expect(html).toMatch(/<link rel="canonical" href="http:\/\/[^"/]+\/help\/getting-started">/);
    expect(html).not.toContain('hreflang');
    setDanishHelpPage('shown');
  });

  test('the address stays when the app starts', async ({ browser }) => {
    const page = await (await browser.newContext({ locale: 'da-DK' })).newPage();
    await page.goto('/da/discover');
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.locator('#boot-skeleton')).toHaveCount(0);
    await expect(page).toHaveURL(/\/da\/discover$/);
  });
});
