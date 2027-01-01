/**
 * Unit tests for the writing guides' server-drawn head (stories GUIDES-2 and GUIDES-3): which
 * addresses are guides pages, the Article and BreadcrumbList data, and the head written into a
 * guide's first HTML (through handleWebsitePage, with a fake database).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { fetchGuideHead, guideStructuredDataTag, parseGuideAddress } from './guide-head';
import { handleWebsitePage, parseWebsiteAddress, type WebsiteHeadHost } from './website-head';
import type { WebsiteMarket } from '../src/lib/websitePlace';

const settings = { supabaseUrl: 'https://db.example.test', anonKey: 'anon' };
const markets: WebsiteMarket[] = [
  { countryCode: 'RO', languages: ['ro', 'en'], listedLanguages: ['ro', 'en'] },
];
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** The live rows the fake database gives for each guide kind. */
const liveRows: Record<string, { entry_key: string; [part: string]: unknown }[]> = {
  guide: [
    {
      entry_key: 'how-to-start-a-story',
      language_code: 'en',
      show_from: '2026-11-28',
      content: {
        title: 'How to start a story',
        summary: 'Start when something changes, and end the first scene on a question.',
        area: 'start',
        author: 'robert',
        intro: 'A good **opening** makes one promise.',
        steps: [
          { heading: 'Start when something changes.', body: 'Begin on the day that is different.' },
        ],
        search: { title: '', description: '', hidden: false },
      },
    },
  ],
  guide_area: [
    {
      entry_key: 'home',
      language_code: 'en',
      show_from: '2026-11-28',
      content: { title: 'Writing guides', summary: 'Short guides.' },
    },
    {
      entry_key: 'start',
      language_code: 'en',
      show_from: '2026-11-28',
      content: { title: 'Start', summary: 'Begin a story.' },
    },
  ],
  guide_author: [
    {
      entry_key: 'robert',
      language_code: 'en',
      show_from: '2026-11-28',
      content: { name: 'Robert', role: 'Founder', bio: 'Wrote the first guides.' },
    },
  ],
};

/** The rows a request asks for: website_content() by its kind, guide_by_address() by the address. */
function rowsAskedBy(init: RequestInit | undefined) {
  const body = JSON.parse(String(init?.body ?? '{}')) as {
    wanted_kind?: string;
    guide_address?: string;
  };
  if (body.wanted_kind !== undefined) return liveRows[body.wanted_kind] ?? [];
  return (liveRows.guide ?? []).filter((row) => row.entry_key === body.guide_address);
}

/** Answers every request from liveRows. */
function fakeDatabase() {
  return vi.spyOn(globalThis, 'fetch').mockImplementation(async (_input, init) => {
    return new Response(JSON.stringify(rowsAskedBy(init)), { status: 200 });
  });
}

/** A host whose head comes from the real fetchGuideHead with the fake database. */
function guideHost(): WebsiteHeadHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml),
    findHead: async (address, place) => {
      const isGuideAddress =
        address.kind !== 'home_page' &&
        address.kind !== 'help_page' &&
        address.kind !== 'help_home';
      if (!isGuideAddress) return null;
      return fetchGuideHead(settings, address, place);
    },
    findMarkets: async () => markets,
    cloudflareCountry: 'RO',
  };
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('parseGuideAddress', () => {
  it('reads the Guides home, an area, a guide and an author', () => {
    expect(parseGuideAddress([])).toEqual({ kind: 'guides_home' });
    expect(parseGuideAddress(['characters'])).toEqual({
      kind: 'guide_area',
      entryKey: 'characters',
    });
    expect(parseGuideAddress(['start', 'how-to-start-a-story'])).toEqual({
      kind: 'guide',
      areaKey: 'start',
      entryKey: 'how-to-start-a-story',
    });
    expect(parseGuideAddress(['authors', 'robert'])).toEqual({
      kind: 'guide_author',
      entryKey: 'robert',
    });
  });

  it('leaves odd addresses alone', () => {
    expect(parseGuideAddress(['a', 'b', 'c'])).toBeNull();
    expect(parseGuideAddress(['Start'])).toBeNull();
    expect(parseGuideAddress(['start', '<script>'])).toBeNull();
  });

  it('is what parseWebsiteAddress uses under "guides", with the place', () => {
    expect(parseWebsiteAddress('/ro/guides/start/how-to-start-a-story/')).toEqual({
      kind: 'guide',
      areaKey: 'start',
      entryKey: 'how-to-start-a-story',
      place: { country: '', language: 'ro' },
    });
    expect(parseWebsiteAddress('/guides')).toEqual({ kind: 'guides_home', place: null });
  });
});

describe('guideStructuredDataTag', () => {
  it('names a real author with an author page, and the trail at the page’s place', () => {
    const tag = guideStructuredDataTag(
      {
        headline: 'How to start a story',
        description: 'Start late.',
        language: 'en',
        modifiedOn: '2026-11-28',
        author: { name: 'Robert', path: '/guides/authors/robert' },
        crumbs: [
          { name: 'Start', path: '/guides/start' },
          { name: 'How to start a story', path: '/guides/start/how-to-start-a-story' },
        ],
      },
      {
        url: 'https://example.test/guides/start/how-to-start-a-story',
        origin: 'https://example.test',
        siteName: 'Brand',
        logo: 'https://example.test/logo.png',
      },
    );
    const data = JSON.parse(/>(.*)<\/script>/.exec(tag)?.[1] ?? '{}') as {
      '@graph': Record<string, unknown>[];
    };
    const [article, trail] = data['@graph'];
    expect(article).toMatchObject({
      '@type': 'Article',
      headline: 'How to start a story',
      inLanguage: 'en',
      dateModified: '2026-11-28',
      author: {
        '@type': 'Person',
        name: 'Robert',
        url: 'https://example.test/guides/authors/robert',
      },
    });
    expect(trail).toMatchObject({
      '@type': 'BreadcrumbList',
      itemListElement: [
        { position: 1, name: 'Start', item: 'https://example.test/guides/start' },
        { position: 2, item: 'https://example.test/guides/start/how-to-start-a-story' },
      ],
    });
    // No HowTo or FAQPage: Google no longer shows them (spec "Guides").
    expect(tag).not.toContain('HowTo');
    expect(tag).not.toContain('FAQPage');
  });

  it('keeps a title with HTML in it inside the data block', () => {
    const tag = guideStructuredDataTag(
      {
        headline: '</script><b>',
        description: '',
        language: 'en',
        modifiedOn: '2026-11-28',
        author: null,
        crumbs: [],
      },
      {
        url: 'https://example.test/guides/a/b',
        origin: 'https://example.test',
        siteName: 'Brand',
        logo: '',
      },
    );
    expect(tag.match(/<\/script>/g)).toHaveLength(1);
  });
});

describe('a guide page’s first HTML', () => {
  it('carries the search title with the brand last, the description, canonical, hreflang and Article data', async () => {
    fakeDatabase();
    const response = await handleWebsitePage(
      new Request('https://example.test/guides/start/how-to-start-a-story'),
      guideHost(),
    );
    const html = await response.text();
    // An empty search title falls back to the heading plus the site's title pattern, brand last.
    expect(html).toContain('>How to start a story · Writing guides · Brand</title>');
    expect(html).toContain(
      '<meta name="description" content="Start when something changes, and end the first scene on a question.">',
    );
    expect(html).toContain(
      '<link rel="canonical" href="https://example.test/guides/start/how-to-start-a-story">',
    );
    expect(html).toContain(
      '<link rel="alternate" hreflang="ro" href="https://example.test/ro/guides/start/how-to-start-a-story">',
    );
    expect(html).toContain('<meta property="og:type" content="article">');
    expect(html).toContain('"@type":"Article"');
    expect(html).toContain('"@type":"BreadcrumbList"');
    // The trail starts at the Guides home's own title from the CMS.
    expect(html).toContain('"name":"Writing guides","item":"https://example.test/guides"');
    // The guide's own words are real text for crawlers that never run JavaScript.
    expect(html).toContain('<h1>How to start a story</h1>');
    expect(html).toContain('A good opening makes one promise.');
    expect(html).not.toContain('noindex');
  });

  it('marks a guide asked for under another area noindex', async () => {
    fakeDatabase();
    const response = await handleWebsitePage(
      new Request('https://example.test/guides/characters/how-to-start-a-story'),
      guideHost(),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('gives an author page its name and bio', async () => {
    fakeDatabase();
    const response = await handleWebsitePage(
      new Request('https://example.test/guides/authors/robert'),
      guideHost(),
    );
    const html = await response.text();
    expect(html).toContain('>Robert · Author of writing guides · Brand</title>');
    expect(html).toContain('<meta name="description" content="Wrote the first guides.">');
    expect(html).toContain('<meta property="og:type" content="website">');
  });

  it('shows the site’s name, never a raw token, in every tag (S1-E11-62)', async () => {
    // Every live text names the site, as staff may write it in the CMS.
    vi.spyOn(globalThis, 'fetch').mockImplementation(async (_input, init) => {
      const rows = JSON.stringify(rowsAskedBy(init)).replace(
        /"(title|summary|subtitle|name|bio)":"/g,
        '"$1":"{{productName}} ',
      );
      return new Response(rows, { status: 200 });
    });
    for (const path of [
      '/guides/start/how-to-start-a-story',
      '/guides/start',
      '/guides/authors/robert',
    ]) {
      const response = await handleWebsitePage(
        new Request(`https://example.test${path}`),
        guideHost(),
      );
      const html = await response.text();
      expect(html, path).toMatch(/<meta name="description" content="Brand /);
      expect(html, path).not.toContain('{{');
    }
  });

  it('sends the Guides home as it is when staff haven’t written its words yet', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response('[]', { status: 200 }));
    const response = await handleWebsitePage(
      new Request('https://example.test/guides'),
      guideHost(),
    );
    expect(response.headers.get('X-Robots-Tag')).toBeNull();
  });
});
