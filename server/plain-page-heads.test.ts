/**
 * Tests for the heads of three public pages that had none (bundle FOOTER-SEO-1, part 2; the SEO
 * doc "Titles and descriptions for pages that have none"): Search (noindex, follow once it shows
 * results), a series and a story's shared plan in Story Atlas (noindex when visitors may not see
 * it), each with its title, description, canonical link and heading as real text, and each going
 * out unchanged when the database can't be reached.
 */
import { readFileSync } from 'node:fs';

import { describe, expect, it, vi } from 'vitest';

import {
  handleSampleAtlasPage,
  parseSampleAtlasAddress,
  sampleAtlasAreaPaths,
  sampleAtlasFactsFrom,
  type SampleAtlasFacts,
} from './sample-atlas-head';
import { handleSearchPage, isSearchPageAddress } from './search-page-head';
import {
  handleSeriesPage,
  parseSeriesAddress,
  seriesFactsFrom,
  type SeriesHeadFacts,
} from './series-head';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** The index.html answer a host would give. */
function indexPage(): Promise<Response> {
  return Promise.resolve(new Response(indexHtml, { headers: { ETag: '"abc"' } }));
}

/** Reads one meta tag's content from a page. */
function metaContent(html: string, attribute: string, name: string): string | undefined {
  const pattern = new RegExp(`<meta ${attribute}="${name}" content="([^"]*)">`);
  return pattern.exec(html)?.[1];
}

describe('Search page head', () => {
  it('knows /search and nothing else', () => {
    expect(isSearchPageAddress('/search')).toBe(true);
    expect(isSearchPageAddress('/search/')).toBe(true);
    expect(isSearchPageAddress('/search/stories')).toBe(false);
    expect(isSearchPageAddress('/discover')).toBe(false);
  });

  it('gives the plain page its title, description, canonical link and heading', async () => {
    const answer = await handleSearchPage(new Request('https://site.test/search'), {
      fetchIndexHtml: indexPage,
    });
    const html = await answer.text();
    expect(html).toContain('>Search free stories, poems and classics · Brand</title>');
    expect(metaContent(html, 'name', 'description')).toContain('Search Brand for free stories');
    expect(html).toContain('<link rel="canonical" href="https://site.test/search">');
    expect(html).toContain('<html lang="en"');
    expect(html).not.toContain('name="robots"');
    expect(answer.headers.get('ETag')).toBeNull();
  });

  it('keeps result pages out of search but lets crawlers follow their links', async () => {
    const answer = await handleSearchPage(new Request('https://site.test/search?q=sad+poems'), {
      fetchIndexHtml: indexPage,
    });
    const html = await answer.text();
    expect(metaContent(html, 'name', 'robots')).toBe('noindex, follow');
    expect(answer.headers.get('X-Robots-Tag')).toBe('noindex, follow');
    // The canonical link drops the query: one address for the page.
    expect(html).toContain('<link rel="canonical" href="https://site.test/search">');
  });

  it('treats an empty query as the plain page', async () => {
    const answer = await handleSearchPage(new Request('https://site.test/search?q=%20'), {
      fetchIndexHtml: indexPage,
    });
    expect(answer.headers.get('X-Robots-Tag')).toBeNull();
  });
});

describe('Series page head', () => {
  const facts: SeriesHeadFacts = {
    seriesName: 'The Salt Mine',
    writerName: '@lia.writes',
    bookTitles: ['Book One', 'Book Two'],
  };

  it('reads a series address and leaves other paths alone', () => {
    expect(parseSeriesAddress('/series/the-salt-mine')).toBe('the-salt-mine');
    expect(parseSeriesAddress('/series/the-salt-mine/')).toBe('the-salt-mine');
    expect(parseSeriesAddress('/series')).toBeNull();
    expect(parseSeriesAddress('/series/Bad Slug')).toBeNull();
    expect(parseSeriesAddress('/series/a/b')).toBeNull();
  });

  it('names the writer by pen name, else @username, and needs a name and a book', () => {
    const row = {
      outcome: 'ok',
      series: { name: 'The Salt Mine' },
      writer: { handle: 'lia.writes', penName: null },
      books: [{ title: 'Book One' }],
    };
    expect(seriesFactsFrom(row)?.writerName).toBe('@lia.writes');
    expect(
      seriesFactsFrom({ ...row, writer: { handle: 'x', penName: 'Lia Moon' } })?.writerName,
    ).toBe('Lia Moon');
    expect(seriesFactsFrom({ ...row, books: [] })).toBeNull();
    expect(seriesFactsFrom({ ...row, outcome: 'not_found' })).toBeNull();
    expect(seriesFactsFrom(null)).toBeNull();
  });

  it('writes the series head with its books as real text', async () => {
    const findHead = vi.fn().mockResolvedValue(facts);
    const answer = await handleSeriesPage(new Request('https://site.test/series/the-salt-mine'), {
      fetchIndexHtml: indexPage,
      findHead,
    });
    const html = await answer.text();
    expect(findHead).toHaveBeenCalledWith('the-salt-mine');
    expect(html).toContain('>The Salt Mine: a series by @lia.writes, free online</title>');
    expect(metaContent(html, 'name', 'description')).toContain('2 books');
    expect(html).toContain('<link rel="canonical" href="https://site.test/series/the-salt-mine">');
    expect(html).toContain('Book Two');
  });

  it('keeps a series visitors may not see out of search', async () => {
    const answer = await handleSeriesPage(new Request('https://site.test/series/hidden'), {
      fetchIndexHtml: indexPage,
      findHead: () => Promise.resolve(null),
    });
    expect(answer.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('sends the page out unchanged when the database can’t be reached', async () => {
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const answer = await handleSeriesPage(new Request('https://site.test/series/the-salt-mine'), {
      fetchIndexHtml: indexPage,
      findHead: () => Promise.reject(new Error('down')),
    });
    expect(await answer.text()).toBe(indexHtml);
    warn.mockRestore();
  });
});

describe('Shared Story Atlas page head', () => {
  const facts: SampleAtlasFacts = {
    storyTitle: 'Ion',
    authorName: 'Liviu Rebreanu',
    sharedAreas: ['characters', 'relationship_map'],
  };

  it('uses the same area addresses as the app', () => {
    // The app's map is read as text: its file's imports reach code the server build can't read.
    const appFile = readFileSync('src/features/atlas/lib/publicPlanAreas.ts', 'utf8');
    const appBlock = /export const areaPaths[^{]*\{([^}]*)\}/.exec(appFile)?.[1] ?? '';
    const appMap = Object.fromEntries(
      [...appBlock.matchAll(/(\w+): '([^']+)'/g)].map(([, area, path]) => [path, area]),
    );
    expect(Object.keys(appMap)).toHaveLength(5);
    expect(sampleAtlasAreaPaths).toEqual(appMap);
  });

  it('reads a shared plan’s address, with or without an entry', () => {
    expect(parseSampleAtlasAddress('/s/ion/atlas/characters')).toEqual({
      storySlug: 'ion',
      areaPath: 'characters',
      itemId: null,
    });
    expect(parseSampleAtlasAddress('/s/ion/atlas/map/abc_1')).toEqual({
      storySlug: 'ion',
      areaPath: 'map',
      itemId: 'abc_1',
    });
    expect(parseSampleAtlasAddress('/s/ion/atlas/nowhere')).toBeNull();
    expect(parseSampleAtlasAddress('/s/ion/2')).toBeNull();
    expect(parseSampleAtlasAddress('/s/ion/atlas/map/a b')).toBeNull();
  });

  it('reads the story, its author and the shared areas', () => {
    const row = {
      outcome: 'ok',
      story: { title: 'Ion', writer_name: 'Liviu Rebreanu' },
      areas: ['characters'],
    };
    expect(sampleAtlasFactsFrom(row)).toEqual({
      storyTitle: 'Ion',
      authorName: 'Liviu Rebreanu',
      sharedAreas: ['characters'],
    });
    expect(sampleAtlasFactsFrom({ ...row, outcome: 'not_found' })).toBeNull();
  });

  it('writes the head on a shared area', async () => {
    const answer = await handleSampleAtlasPage(new Request('https://site.test/s/ion/atlas/map/'), {
      fetchIndexHtml: indexPage,
      findHead: () => Promise.resolve(facts),
    });
    const html = await answer.text();
    expect(html).toContain('>Ion: characters, places and story map</title>');
    expect(metaContent(html, 'name', 'description')).toContain('in Ion by Liviu Rebreanu');
    expect(html).toContain('<link rel="canonical" href="https://site.test/s/ion/atlas/map">');
  });

  it('keeps an area the writer doesn’t share out of search', async () => {
    const answer = await handleSampleAtlasPage(
      new Request('https://site.test/s/ion/atlas/timeline'),
      {
        fetchIndexHtml: indexPage,
        findHead: () => Promise.resolve(facts),
      },
    );
    expect(answer.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('leaves a story page or chapter to the story’s own head', async () => {
    const findHead = vi.fn();
    const answer = await handleSampleAtlasPage(new Request('https://site.test/s/ion/1'), {
      fetchIndexHtml: indexPage,
      findHead,
    });
    expect(findHead).not.toHaveBeenCalled();
    expect(await answer.text()).toBe(indexHtml);
  });
});
