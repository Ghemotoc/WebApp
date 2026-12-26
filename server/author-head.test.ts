/**
 * Tests for what search engines read on a classic writer's page (story S1-E5-17): the title and
 * description, the links between languages, the schema.org data and the answers for a name without
 * a page, a changed address and a database that can't be reached.
 */
import { describe, expect, it, vi } from 'vitest';

import {
  fetchAuthorHead,
  handleAuthorPage,
  parseAuthorAddress,
  type AuthorHead,
  type MovedAuthor,
} from './author-head';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A made-up writer with a biography in English. */
const writer: AuthorHead = {
  slug: 'ana-testescu',
  name: 'Ana Testescu',
  birthYear: -70,
  diedYear: 1889,
  texts: { en: { lede: 'Storyteller', bio: 'First.\n\nSecond.', fun_fact: 'Bees.' } },
  wikidataId: 'Q1',
  worksCount: 24,
  works: [
    { title: 'Amintiri', slug: 'amintiri' },
    { title: 'Ursul </script>', slug: 'ursul' },
  ],
};

/**
 * Asks for an address.
 *
 * @param path - the address
 * @param head - what the database answers, or 'down' when it can't be reached
 * @returns the answer
 */
function ask(path: string, head: AuthorHead | MovedAuthor | null | 'down'): Promise<Response> {
  return handleAuthorPage(new Request(`https://example.test${path}`), {
    fetchIndexHtml: async () =>
      new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } }),
    findHead: async () => {
      if (head === 'down') throw new Error('offline');
      return head;
    },
  });
}

/** The page's schema.org data. */
function dataOf(html: string) {
  const json = /<script type="application\/ld\+json">(.*?)<\/script>/s.exec(html)?.[1] ?? '{}';
  return JSON.parse(json) as Record<string, Record<string, unknown>>;
}

describe('parseAuthorAddress', () => {
  it('reads the slug and the language, and leaves other addresses alone', () => {
    expect(parseAuthorAddress('/authors/ion-creanga')).toEqual({
      slug: 'ion-creanga',
      language: 'en',
    });
    expect(parseAuthorAddress('/ro/authors/ion-creanga/')?.language).toBe('ro');
    expect(parseAuthorAddress('/authors')).toBeNull();
    expect(parseAuthorAddress('/authors/a/b')).toBeNull();
  });
});

describe('the first HTML of a writer’s page', () => {
  it('has the title, the canonical link, the other languages and the words', async () => {
    const response = await ask('/authors/ana-testescu', writer);
    const html = await response.text();
    expect(response.status).toBe(200);
    expect(html).toContain('Ana Testescu: life, fun fact and 24 works to read free</title>');
    expect(html).toContain(
      '<link rel="canonical" href="https://example.test/authors/ana-testescu">',
    );
    expect(html).toContain('hreflang="ro" href="https://example.test/ro/authors/ana-testescu"');
    expect(html).toContain('hreflang="x-default" href="https://example.test/authors/ana-testescu"');
    expect(html).toContain('<h1>Ana Testescu</h1>');
    expect(html).toContain('Second.');
    expect(html).toContain('<a href="/s/amintiri">Amintiri</a>');
  });

  it('describes the person and the works, and no title can close the script', async () => {
    const data = dataOf(await (await ask('/authors/ana-testescu', writer)).text());
    expect(data.about).toEqual({
      '@type': 'Person',
      name: 'Ana Testescu',
      birthDate: '-0070',
      deathDate: '1889',
      sameAs: 'https://www.wikidata.org/wiki/Q1',
    });
    expect(data.mainEntity).toMatchObject({
      numberOfItems: 24,
      itemListElement: [{ name: 'Amintiri' }, { name: 'Ursul </script>' }],
    });
  });

  it('promises no life for a writer without a biography', async () => {
    const html = await (await ask('/authors/ana-testescu', { ...writer, texts: {} })).text();
    expect(html).toContain('Ana Testescu: 24 works to read free online</title>');
    expect(html).not.toContain('Who was');
  });

  it('answers 404 for a name without a page', async () => {
    expect((await ask('/authors/nobody', null)).status).toBe(404);
  });

  it('forwards a changed address for good and keeps the language', async () => {
    const response = await ask('/ro/authors/old-name?x=1', { movedTo: 'ana-testescu' });
    expect(response.status).toBe(301);
    expect(response.headers.get('Location')).toBe('/ro/authors/ana-testescu?x=1');
  });

  it('still sends the page when the database cannot be reached', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const response = await ask('/authors/ana-testescu', 'down');
    expect(response.status).toBe(200);
    expect(await response.text()).not.toContain('canonical');
  });
});

describe('fetchAuthorHead', () => {
  const settings = { supabaseUrl: 'https://database.test', anonKey: 'public' };
  const row = {
    id: 'author-1',
    slug: 'ana-testescu',
    name: 'Ana Testescu',
    birth_year: null,
    died_year: 1889,
    texts: {},
    wikidata_id: null,
    works_count: 3,
    best: { title: 'Amintiri', slug: 'amintiri' },
  };

  it('reads the page and links the other works once', async () => {
    const answers: Record<string, unknown> = {
      classic_author_page: row,
      browse_stories: { stories: [row.best, { title: 'Ursul', slug: 'ursul' }] },
    };
    vi.stubGlobal('fetch', async (address: string) =>
      Response.json(answers[String(address).split('/').pop() ?? '']),
    );
    const head = (await fetchAuthorHead(settings, 'ana-testescu', 'en')) as AuthorHead;
    expect(head.works.map((work) => work.slug)).toEqual(['amintiri', 'ursul']);
    vi.unstubAllGlobals();
  });

  it('keeps the page when only the list of works fails', async () => {
    vi.stubGlobal('fetch', async (address: string) =>
      String(address).endsWith('classic_author_page')
        ? Response.json(row)
        : new Response('', { status: 500 }),
    );
    const head = (await fetchAuthorHead(settings, 'ana-testescu', 'en')) as AuthorHead;
    expect(head.works).toHaveLength(1);
    vi.unstubAllGlobals();
  });
});
