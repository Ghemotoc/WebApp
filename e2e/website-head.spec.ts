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
  const html = await (await request.get('/')).text();
  // The seed's search description (HEADLINE-1, canvas Version 57).
  expect(html).toContain(
    '<meta name="description" content="Citește mai mult. Scrie mai mult. Discută cu lumea. Povești gratuite, de la clasici la scriitori noi.">',
  );
  // LOCALISE-1: the address without a place is read at the visitor's place, and the canonical link
  // names that place, with one alternate per open language of each open market.
  expect(html).toMatch(/<link rel="canonical" href="http:\/\/[^"]+\/ro\/ro">/);
  expect(html).toMatch(/<link rel="alternate" hreflang="en-RO" href="http:\/\/[^"]+\/ro\/en">/);
  // SEO-FIX-4: the seed's search title is the share title and leads the <title>.
  expect(html).toContain(
    '<meta property="og:title" content="Citește și scrie povești, poezii și clasici">',
  );
  expect(html).toMatch(/<title data-page-head[^>]*>Citește și scrie povești, poezii și clasici · /);
  // SEO-FIX-4: the home page's questions go into the first HTML with their answers.
  expect(html).toMatch(/<h3>[^<]+\?<\/h3><p>[^<]+<\/p>/);
});

test('a help page carries its own title and first lines, and an unknown one is noindex', async ({
  request,
}) => {
  const helpPage = await request.get('/help/getting-started');
  expect(await helpPage.text()).toContain('<meta property="og:title" content="Primii pași">');
  expect(helpPage.headers()['x-robots-tag']).toBeUndefined();
  const unknown = await request.get('/help/no-such-page');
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
  const robots = await (await request.get('/robots.txt')).text();
  expect(robots).toContain('Disallow: /staff');
  expect(robots).toMatch(/Sitemap: http:\/\/[^\n]+\/sitemap\.xml/);
});
