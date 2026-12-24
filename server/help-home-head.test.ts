/**
 * Tests for the help centre's search and share words (bundle SEO-FIX-1): Google listed
 * "/ro/ro/help" (now "/ro/help", LANG-1) as a duplicate because it went out with no title, canonical link or words.
 */
import { describe, expect, it } from 'vitest';

import { helpHomeHead } from './help-home-head';
import { fetchWebsiteHead, handleWebsitePage, type WebsiteHeadHost } from './website-head';
import englishCommon from '../src/locales/en/common.json';
import romanianCommon from '../src/locales/ro/common.json';
import swedishCommon from '../src/locales/sv/common.json';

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
    const finnish = helpHomeHead({ country: 'fi', language: 'fi' });
    expect(finnish.title).toBe(englishCommon.website.help.heading);
    expect(finnish.language).toBe('en');
  });

  it('uses the Swedish words for Swedish (S1-E18-05)', () => {
    const swedish = helpHomeHead({ country: 'se', language: 'sv' });
    expect(swedish.title).toBe(swedishCommon.website.help.heading);
    expect(swedish.language).toBe('sv');
  });
});

describe('the help centre page', () => {
  it('goes out with its own title, canonical link, other languages and words', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/ro/help'),
      helpCentreHost(),
    );
    const html = await response.text();
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/help">');
    expect(html).toContain('<link rel="alternate" hreflang="en" href="https://example.test/help">');
    expect(html).toContain(
      `<title data-page-head data-site-name="Brand">Ajutor · Cont, scris, citit și siguranță · Brand</title>`,
    );
    expect(html).toContain(`<h1>${romanianCommon.website.help.heading}</h1>`);
    expect(html).not.toContain('noindex');
  });

  it('reads the plain address as the English page, wherever the visitor is (LANG-1)', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/help', { headers: { 'CF-IPCountry': 'RO' } }),
      helpCentreHost(),
    );
    const html = await response.text();
    expect(html).toContain('<link rel="canonical" href="https://example.test/help">');
  });
});
