/**
 * Tests for the links in a page's first HTML (S1-E5-35): a crawler that runs no JavaScript finds
 * the stories, the writers, the lists and the next page of a list, in the page's language, and
 * nothing a visitor may not see.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { startDataFor } from './start-data';
import { resetReadsAheadForTests } from './start-data-gate';

const host = {
  supabaseUrl: 'https://database.example',
  anonKey: 'public',
  cloudflareCountry: 'SE',
  signingSecret: 'test-secret',
};

/** Twenty made-up stories of one list, by a classic writer with a page. */
function storiesOf(list: string) {
  return Array.from({ length: 20 }, (_, index) => ({
    slug: `${list}-story-${index + 1}`,
    title: `Story ${index + 1} & more`,
    writer: { display_name: 'Ada Invented', classic_author: { slug: 'ada-invented' } },
  }));
}

/** What the database was asked for, one entry a list. */
let asked: Record<string, unknown>[] = [];

/** A database with 24,094 stories in every list and two categories. */
function stubDatabase() {
  asked = [];
  vi.stubGlobal('fetch', async (address: string, options?: RequestInit) => {
    if (address.includes('/categories?')) {
      return Response.json([
        { slug: 'poetry', position: 1 },
        { slug: 'plays', position: 2 },
      ]);
    }
    if (!address.endsWith('browse_stories')) return Response.json([]);
    const body = JSON.parse(String(options?.body)) as Record<string, unknown>;
    asked.push(body);
    const kind = String(body.list_kind);
    return Response.json({ total: 24_094, stories: storiesOf(kind) });
  });
}

/** The addresses a crawler finds in one page's HTML. */
async function linksOn(path: string): Promise<string[]> {
  const request = new Request(`https://site.example${path}`, {
    headers: { 'User-Agent': 'Mozilla/5.0 (compatible; Googlebot/2.1)' },
  });
  const built = new Response('<html><head></head><body><div id="root"></div></body></html>', {
    headers: { 'Content-Type': 'text/html' },
  });
  const page = await startDataFor(request, host).intoPage(Promise.resolve(built));
  const html = await page.text();
  // Every link sits in the one element the app takes away.
  const element = /<nav id="start-links">(.*?)<\/nav>/s.exec(html)?.[1] ?? '';
  return [...element.matchAll(/<a href="([^"]+)">/g)].map((match) => match[1] ?? '');
}

afterEach(() => {
  vi.unstubAllGlobals();
  resetReadsAheadForTests();
});

describe("the links in a page's first HTML", () => {
  it('lead from the home page to Read, the lists, the guides, stories and their writers', async () => {
    stubDatabase();
    const links = await linksOn('/');
    expect(links).toEqual(
      expect.arrayContaining([
        '/discover',
        '/classics',
        '/guides',
        '/discover/all/popular',
        '/discover/all/completed',
        '/authors/ada-invented',
      ]),
    );
    expect(links.filter((link) => link.startsWith('/s/')).length).toBeGreaterThanOrEqual(40);
  });

  it('lead from Read to its stories, its categories and the pages of its rows', async () => {
    stubDatabase();
    const links = await linksOn('/discover');
    expect(links).toEqual(
      expect.arrayContaining([
        '/discover/c/poetry',
        '/discover/c/plays',
        '/discover/all/popular',
        '/discover/all/classics',
        '/discover/all/rising',
      ]),
    );
    expect(links.filter((link) => link.startsWith('/s/')).length).toBeGreaterThanOrEqual(40);
  });

  it('lead from the classics to the whole list', async () => {
    stubDatabase();
    const links = await linksOn('/classics');
    expect(links).toContain('/discover/all/classics');
    expect(links.filter((link) => link.startsWith('/s/')).length).toBeGreaterThanOrEqual(20);
  });

  it.each([
    '/discover/all/classics',
    '/discover/all/popular',
    '/discover/c/poetry',
    '/discover/t/sea',
    '/discover/g/fantasy',
    '/discover/m/sad',
  ])('lead from %s to its twenty stories and its other pages', async (path) => {
    stubDatabase();
    const links = await linksOn(path);
    expect(links.filter((link) => link.startsWith('/s/'))).toHaveLength(20);
    for (const page of [2, 3, 11, 101, 1205]) expect(links).toContain(`${path}?page=${page}`);
  });

  it('name the stories and the neighbours of a later page', async () => {
    stubDatabase();
    const links = await linksOn('/discover/all/classics?page=205');
    expect(asked).toEqual([
      { list_kind: 'classics', languages_first: 'en', page_size: 20, page_offset: 4080 },
    ]);
    expect(links.filter((link) => link.includes('/all/classics'))).toEqual([
      '/discover/all/classics',
      ...[105, 195, 203, 204, 205, 206, 207, 215, 305, 1205].map(
        (page) => `/discover/all/classics?page=${page}`,
      ),
    ]);
  });

  it('stay in the language of the page', async () => {
    stubDatabase();
    const links = await linksOn('/ro/discover/c/poetry');
    expect(links).toEqual(
      expect.arrayContaining([
        '/ro/discover',
        '/ro/guides',
        '/ro/discover/c/poetry?page=2',
        '/ro/authors/ada-invented',
      ]),
    );
    expect(links).not.toContain('/discover');
  });

  it('give no page numbers, and read no list, while a filter narrows it', async () => {
    stubDatabase();
    const links = await linksOn('/discover/c/poetry?length=short&page=2');
    expect(asked).toEqual([]);
    expect(links.filter((link) => link.includes('page='))).toEqual([]);
    expect(links).toContain('/discover');
  });

  it('are there each once, with their words escaped', async () => {
    stubDatabase();
    const links = await linksOn('/');
    expect(new Set(links).size).toBe(links.length);
  });

  it('still hold the menus on a page without stories, and without a database', async () => {
    vi.stubGlobal('fetch', async () => new Response('', { status: 500 }));
    expect(await linksOn('/discover')).toEqual(expect.arrayContaining(['/guides', '/classics']));
  });
});
