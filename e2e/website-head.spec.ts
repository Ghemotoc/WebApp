/**
 * End-to-end tests for the website pages' search and share tags (story S1-E11-37; bundle SEO-1b).
 * What a search engine or a share bot reads before any JavaScript runs: the home page's and a help
 * page's description, canonical link and Open Graph title, noindex on an unknown help address, and
 * the sitemap and robots file (S1-E11-38).
 * The local server answers from the seeded CMS content with Romania as the country, as
 * server/pages-functions-plugin.ts sets it.
 */
import { expect, test } from './support/test';

test('the home page carries its description, canonical link and share tags for search engines', async ({
  request,
}) => {
  const html = await (await request.get('/ro')).text();
  // The home page's search description (S1-E11-85).
  expect(html).toContain(
    '<meta name="description" content="Citește gratuit online povești, poezii și cărți clasice. Scrie o poveste, public-o capitol cu capitol și discută despre ea cu cititorii.">',
  );
  // LANG-1: the Romanian page names itself canonical, with one alternate per listed language and
  // English at the plain address.
  expect(html).toMatch(/<link rel="canonical" href="http:\/\/[^"]+\/ro">/);
  expect(html).toMatch(/<link rel="alternate" hreflang="en" href="http:\/\/[^"]+\/">/);
  // SEO-FIX-4: the search title is the share title and the <title>; with the site's name after it,
  // it would pass 60 characters, so it goes out alone (src/lib/searchTitle.ts).
  expect(html).toContain(
    '<meta property="og:title" content="Citește și scrie povești și poezii online, gratuit">',
  );
  expect(html).toMatch(
    /<title data-page-head[^>]*>Citește și scrie povești și poezii online, gratuit<\/title>/,
  );
  // S1-E11-85: the first HTML names the live number of classics, never a raw token.
  expect(html).not.toContain('{{');
  // SEO-FIX-4: the home page's questions go into the first HTML with their answers.
  expect(html).toMatch(/<h3>[^<]+\?<\/h3><p>[^<]+<\/p>/);
});

test('a help page carries its own title and first lines, and an unknown one is a 404 with noindex', async ({
  request,
}) => {
  const helpPage = await request.get('/ro/help/getting-started');
  expect(await helpPage.text()).toContain('<meta property="og:title" content="Primii pași">');
  expect(helpPage.headers()['x-robots-tag']).toBeUndefined();
  const unknown = await request.get('/help/no-such-page');
  expect(unknown.status()).toBe(404);
  expect(unknown.headers()['x-robots-tag']).toBe('noindex');
});

test('the sitemap lists public pages on the site’s own address, and the robots file points to it', async ({
  request,
}) => {
  // S1-E11-38; SITEMAP-1: /sitemap.xml is an index that points to the files of addresses.
  const index = await request.get('/sitemap.xml');
  expect(index.headers()['content-type']).toContain('application/xml');
  const indexXml = await index.text();
  expect(indexXml).toContain('<sitemapindex');
  expect(indexXml).toMatch(/<loc>http:\/\/[^<]+\/sitemaps\/1\.xml<\/loc>/);
  // The first file holds the addresses, each on the site's own address.
  const sitemap = await request.get('/sitemaps/1.xml');
  expect(sitemap.headers()['content-type']).toContain('application/xml');
  const xml = await sitemap.text();
  expect(xml).toMatch(/<loc>http:\/\/[^<]+\/help\/getting-started<\/loc>/);
  expect(xml).not.toContain('/staff');
  // S1-E11-62: only final addresses, never the older /<country>/<language>/ form that forwards.
  expect(xml).not.toMatch(/<loc>http:\/\/[^/<]+\/ro\/(en|ro)[/<]/);
  const robots = await (await request.get('/robots.txt')).text();
  expect(robots).toContain('Disallow: /staff');
  expect(robots).toMatch(/Sitemap: http:\/\/[^\n]+\/sitemap\.xml/);
});
