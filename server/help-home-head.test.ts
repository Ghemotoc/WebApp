/**
 * Tests for the help centre's search and share words (bundle SEO-FIX-1): Google listed
 * "/ro/ro/help" as a duplicate because it went out with no title, canonical link or words.
 */
import { describe, expect, it } from 'vitest';

import { helpHomeHead } from './help-home-head';
import { fetchWebsiteHead, handleWebsitePage, type WebsiteHeadHost } from './website-head';
import englishCommon from '../src/locales/en/common.json';
import romanianCommon from '../src/locales/ro/common.json';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** Romania open in Romanian and English, as on the live site. */
const romania = { countryCode: 'RO', languages: ['ro', 'en'], listedLanguages: ['ro', 'en'] };

/**
 * A host that answers the help centre the way Cloudflare's function does: through
 * fetchWebsiteHead, which never reaches the database for the help centre.
 */
function helpCentreHost(): WebsiteHeadHost {
  const unusedDatabase = { supabaseUrl: 'http://database.invalid', anonKey: 'unused' };
  return {
    fetchIndexHtml: async () =>
      new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } }),
    findHead: (address, place) => fetchWebsiteHead(unusedDatabase, address, place),
    findMarkets: async () => [romania],
  };
}

describe('helpHomeHead', () => {
  it('uses the Romanian locale words for a Romanian address', () => {
    const head = helpHomeHead({ country: 'ro', language: 'ro' });
    expect(head.title).toBe(romanianCommon.website.help.heading);
    expect(head.tabTitle).toBe(romanianCommon.website.help.eyebrow);
    expect(head.description).toBe(romanianCommon.website.help.intro);
    expect(head.language).toBe('ro');
    expect(head.isHidden).toBe(false);
  });

  it('uses the English words for English and for a language with no locale file', () => {
    expect(helpHomeHead({ country: 'ro', language: 'en' }).title).toBe(
      englishCommon.website.help.heading,
    );
    const swedish = helpHomeHead({ country: 'se', language: 'sv' });
    expect(swedish.title).toBe(englishCommon.website.help.heading);
    expect(swedish.language).toBe('en');
  });
});

describe('the help centre page', () => {
  it('goes out with its own title, canonical link, other languages and words', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/ro/ro/help'),
      helpCentreHost(),
    );
    const html = await response.text();
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/ro/help">');
    expect(html).toContain(
      '<link rel="alternate" hreflang="en-RO" href="https://example.test/ro/en/help">',
    );
    expect(html).toContain(
      `<title data-page-head data-site-name="Brand">Ajutor · Cont, scris, citit și siguranță · Brand</title>`,
    );
    expect(html).toContain(`<h1>${romanianCommon.website.help.heading}</h1>`);
    expect(html).not.toContain('noindex');
  });

  it('points the older address at the one with the country and language', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/help', { headers: { 'CF-IPCountry': 'RO' } }),
      helpCentreHost(),
    );
    const html = await response.text();
    expect(html).toMatch(
      /<link rel="canonical" href="https:\/\/example\.test\/ro\/(ro|en)\/help">/,
    );
  });
});
