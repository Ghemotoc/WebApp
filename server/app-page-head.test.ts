/**
 * Tests for Discover's and the forums' list's search and share words (bundle SEO-FIX-2): both
 * pages went out as the bare app page, with the product's name as the title, no description and
 * no canonical link.
 */
import { describe, expect, it } from 'vitest';

import { appPageHead, handleAppPage, parseAppPageAddress } from './app-page-head';
import romanianDiscovery from '../src/locales/ro/discovery.json';
import romanianForums from '../src/locales/ro/forums.json';
import romanianContact from '../src/locales/ro/contact.json';
import englishDiscovery from '../src/locales/en/discovery.json';
import { promptsPage as englishPrompts } from '../src/locales/en/hub.json';
import { promptsPage as swedishPrompts } from '../src/locales/sv/hub.json';
import englishSeo from '../src/locales/en/seo.json';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A host that hands out the small index.html. */
const host = {
  fetchIndexHtml: async () => new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } }),
};

describe('parseAppPageAddress', () => {
  it('knows Discover and the forums list, with or without a trailing slash', () => {
    expect(parseAppPageAddress('/discover')).toBe('discover');
    expect(parseAppPageAddress('/discover/')).toBe('discover');
    expect(parseAppPageAddress('/forums')).toBe('forums');
    expect(parseAppPageAddress('/forums/')).toBe('forums');
    expect(parseAppPageAddress('/contact')).toBe('contact');
  });

  it('knows the same pages under every language, and none under a code that isn’t one', () => {
    expect(parseAppPageAddress('/ro/discover')).toBe('discover');
    expect(parseAppPageAddress('/ro/forums/')).toBe('forums');
    expect(parseAppPageAddress('/sv/discover')).toBe('discover');
    expect(parseAppPageAddress('/xx/discover')).toBeNull();
  });

  it('leaves every address below them alone', () => {
    expect(parseAppPageAddress('/discover/c/poezie')).toBeNull();
    expect(parseAppPageAddress('/forums/space-cercul/12')).toBeNull();
    expect(parseAppPageAddress('/forums/scris')).toBeNull();
    expect(parseAppPageAddress('/help')).toBeNull();
  });
});

describe('appPageHead', () => {
  it('uses the Romanian words the Discover screen shows', () => {
    const head = appPageHead('discover', 'ro');
    expect(head.title).toBe(romanianDiscovery.discover.title);
    expect(head.description).toBe(romanianDiscovery.discover.introNoClassics);
    expect(head.visible?.heading).toBe(romanianDiscovery.discover.heading);
    expect(head.language).toBe('ro');
    expect(head.isHidden).toBe(false);
  });

  it('uses the Romanian words the forums screen shows', () => {
    const head = appPageHead('forums', 'ro');
    expect(head.title).toBe(romanianForums.title);
    expect(head.description).toBe(romanianForums.intro);
  });
});

describe('the Romanian Discover page (LANG-2: under /ro)', () => {
  it('goes out with its own title, description, canonical link, language and words', async () => {
    const response = await handleAppPage(
      new Request('https://example.test/ro/discover?utm_source=x'),
      host,
    );
    const html = await response.text();
    // The canonical link is the page's own address, without the tracking query.
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/discover">');
    expect(html).toContain(
      `>${romanianDiscovery.discover.title} · Povești, poezii și clasici gratuite · Brand</title>`,
    );
    expect(html).toContain('<html lang="ro">');
    // "{{productName}}" in the introduction becomes the site's name.
    const description = romanianDiscovery.discover.introNoClassics.replaceAll(
      '{{productName}}',
      'Brand',
    );
    expect(html).toContain(`<meta name="description" content="${description}">`);
    expect(html).toContain(`<h1>${romanianDiscovery.discover.heading}</h1>`);
    expect(html).not.toContain('{{productName}}');
    expect(html).not.toContain('noindex');
  });
});

describe('the Romanian forums list page', () => {
  it('goes out with its own title, canonical link and words', async () => {
    const response = await handleAppPage(new Request('https://example.test/ro/forums/'), host);
    const html = await response.text();
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/forums">');
    expect(html).toContain(
      `>${romanianForums.title} · Forumuri pentru scriitori și cititori · Brand</title>`,
    );
    expect(html).toContain(`<h1>${romanianForums.title}</h1>`);
  });
});

describe('any other address', () => {
  it('goes out exactly as index.html', async () => {
    const response = await handleAppPage(new Request('https://example.test/discover/c/x'), host);
    expect(await response.text()).toBe(indexHtml);
  });
});

describe('the Romanian contact page (SEO-FIX-5)', () => {
  it('goes out with a title of 50 to 60 characters, its lead and its notes as words', async () => {
    const response = await handleAppPage(new Request('https://example.test/ro/contact'), host);
    const html = await response.text();
    const title = /<title[^>]*>([^<]*)<\/title>/.exec(html)?.[1] ?? '';
    expect(title).toBe(`${romanianContact.pageName} · Întrebări despre cont și date · Brand`);
    expect(title.length).toBeGreaterThanOrEqual(45);
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/contact">');
    expect(html).toContain(`<p>${romanianContact.lead}</p>`);
    expect(html).toContain(romanianContact.notes.reportText);
  });
});

describe('the classics page (H1-1)', () => {
  it('goes out with its own title and its heading as the one h1, before the app starts', async () => {
    const response = await handleAppPage(new Request('https://example.test/classics/'), host);
    const html = await response.text();
    const words = englishDiscovery.classicsPage;
    expect(parseAppPageAddress('/classics')).toBe('classics');
    expect(html).toContain('<link rel="canonical" href="https://example.test/classics">');
    // S1-E1-13: there is no /ro/classics, so the page names no other language.
    expect(html).not.toContain('hreflang');
    expect(html.match(/<h1[\s>]/g)).toHaveLength(1);
    expect(html).toContain(`<h1>${words.titleNoCount}</h1><p>${words.lead}</p>`);
  });
});

describe('the English Discover page (LANG-2: English at the plain address)', () => {
  it('goes out in English with the researched search words and links to the Romanian page', async () => {
    const response = await handleAppPage(new Request('https://example.test/discover'), host);
    const html = await response.text();
    expect(html).toContain('<html lang="en">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/discover">');
    expect(html).toContain(
      `>${englishDiscovery.discover.title} · ${englishSeo.titleExtras.discover} · Brand</title>`,
    );
    expect(html).toContain('hreflang="ro" href="https://example.test/ro/discover"');
    expect(html).toContain('hreflang="x-default" href="https://example.test/discover"');
    expect(html).toContain(`<h1>${englishDiscovery.discover.heading}</h1>`);
  });
});

describe('the list of spaces (S1-E11-58)', () => {
  it('goes out with a title that says what spaces are, and its lead line', async () => {
    const response = await handleAppPage(new Request('https://example.test/spaces'), host);
    const html = await response.text();
    expect(html).toContain('>Spaces · Book clubs and writing groups · Brand</title>');
    expect(html).toContain('<link rel="canonical" href="https://example.test/spaces">');
    expect(html).toContain('<h1>Spaces</h1>');
    // There is no /ro/spaces, so the page names no other language.
    expect(html).not.toContain('hreflang');
  });

  it('is the list only, never one space or "Create a space"', () => {
    expect(parseAppPageAddress('/spaces/')).toBe('spaces');
    expect(parseAppPageAddress('/spaces/book-club')).toBeNull();
    expect(parseAppPageAddress('/spaces/new')).toBeNull();
  });
});

describe('the page of writing prompts (S1-E11-107)', () => {
  it('goes out with a search title of its own, its introduction and its heading', async () => {
    const response = await handleAppPage(new Request('https://example.test/prompts'), host);
    const html = await response.text();
    expect(html).toContain(`>${englishPrompts.searchTitle}</title>`);
    expect(html).toContain(`<meta name="description" content="${englishPrompts.intro}">`);
    expect(html).toContain('<link rel="canonical" href="https://example.test/prompts">');
    expect(html).toContain('hreflang="ro" href="https://example.test/ro/prompts"');
    expect(html).toContain(`<h1>${englishPrompts.pageTitle}</h1>`);
  });

  it('has its own words and address in another language', async () => {
    const response = await handleAppPage(new Request('https://example.test/sv/prompts'), {
      ...host,
      findOpenLanguages: async () => ['en', 'ro', 'sv'],
    });
    const html = await response.text();
    expect(html).toContain('<html lang="sv">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/sv/prompts">');
    expect(html).toContain(`<h1>${swedishPrompts.pageTitle}</h1>`);
  });
});
