/**
 * Tests for the answers the server sends along with a page (SPEED-2): what goes in, what is left
 * out, who gets none, and that the page always goes out whatever the database does.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { pageFromSearch } from '../src/lib/pageNumbers';
import { startRequestKey, type StartData } from '../src/lib/startDataFormat';
import { listQuestionCases } from '../src/test/listQuestions';

import { likelyLanguageOf, startDataFor, startReadsFor } from './start-data';
import { resetReadsAheadForTests } from './start-data-gate';

const host = {
  supabaseUrl: 'https://database.example',
  anonKey: 'public',
  cloudflareCountry: 'RO',
  signingSecret: 'test-secret',
};

/** What a person's browser sends when it opens a page. */
const browserHeaders = {
  'User-Agent': 'Mozilla/5.0 (Macintosh) Version/19.0 Safari/605.1.15',
  'Sec-Fetch-Dest': 'document',
};

/** A browser's request for one address of the site. */
function pageRequest(path: string, headers: Record<string, string> = browserHeaders): Request {
  return new Request(`https://site.example${path}`, { headers });
}

/** A page as the site's own handler builds it. */
function builtPage(): Promise<Response> {
  return Promise.resolve(
    new Response('<html><head></head><body></body></html>', {
      headers: { 'Content-Type': 'text/html', ETag: '"one"' },
    }),
  );
}

/** The answers written into a page, or null when it has none. */
async function answersIn(page: Response): Promise<StartData | null> {
  const json = /id="start-data">(.*?)<\/script>/.exec(await page.text())?.[1];
  return json === undefined ? null : (JSON.parse(json) as StartData);
}

afterEach(() => {
  vi.unstubAllGlobals();
  vi.useRealTimers();
  resetReadsAheadForTests();
});

describe('the answers the server sends along', () => {
  it('fill a nearly empty shelf with other languages, as the app does (S1-E5-24)', async () => {
    // One Romanian story people read this week, and plenty of finished ones.
    const database = vi.fn<typeof fetch>(async (_address, options) => {
      const body = typeof options?.body === 'string' ? options.body : '{}';
      const { list_kind: kind, language } = JSON.parse(body) as Record<string, unknown>;
      return Response.json({ total: kind === 'trending' && language === 'ro' ? 1 : 40 });
    });
    vi.stubGlobal('fetch', database);

    const page = await startDataFor(pageRequest('/ro'), host).intoPage(builtPage());

    const visitors = (await answersIn(page))?.visitors ?? {};
    const filled = (kind: string) =>
      startRequestKey(
        'https://database.example/rest/v1/rpc/browse_stories',
        JSON.stringify({ list_kind: kind, languages_first: 'ro', page_size: 21, page_offset: 0 }),
      );
    expect(visitors[filled('trending')]).toEqual({ total: 40 });
    expect(visitors[filled('completed')]).toBeUndefined();
  });

  it("hold the first screen's reads, asked as a visitor with the signed country", async () => {
    const database = vi.fn<typeof fetch>(async () => Response.json(['</script>']));
    vi.stubGlobal('fetch', database);
    const request = pageRequest('/c/about');

    const page = await startDataFor(request, host).intoPage(builtPage());

    // The page now holds this visitor's country, so no shared cache may keep it.
    expect(page.headers.get('Cache-Control')).toBe('private, max-age=0, must-revalidate');
    expect(page.headers.get('ETag')).toBeNull();
    const data = await answersIn(page);
    const landing = startRequestKey(
      'https://database.example/rest/v1/rpc/landing_page',
      '{"page_slug":"about"}',
    );
    expect(data?.visitors[landing]).toEqual(['</script>']);
    // About us ends with its live numbers, so they come with the page too (S1-E5-15).
    const numbers = startRequestKey(
      'https://database.example/rest/v1/rpc/about_page_numbers',
      '{}',
    );
    expect(data?.visitors[numbers]).toEqual(['</script>']);
    expect(data?.country?.country).toBe('RO');
    for (const [, options] of database.mock.calls) {
      const headers = new Headers(options?.headers);
      expect(headers.get('Authorization')).toBe('Bearer public');
      expect(headers.get('X-Viewer-Country')).toBe(data?.country?.token);
    }
  });

  it('bring the province or state with its signed token, for its own age rule (REGION-1)', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>(async () => Response.json([])),
    );
    const canada = { ...host, cloudflareCountry: 'CA', cloudflareRegionCode: 'QC' };

    const page = await startDataFor(pageRequest('/c/about'), canada).intoPage(builtPage());

    const data = await answersIn(page);
    expect(data?.country?.region).toBe('QC');
    expect(data?.country?.regionToken).toMatch(/^r1\.CA\.QC\./);
  });

  it('leave out a read the database refused, and one that is late', async () => {
    vi.useFakeTimers();
    vi.stubGlobal('fetch', (address: string) => {
      if (address.endsWith('landing_page')) return new Promise(() => undefined);
      if (address.endsWith('about_cover_wall'))
        return Promise.resolve(Response.json({}, { status: 500 }));
      return Promise.resolve(Response.json(['fine']));
    });
    const request = pageRequest('/c/about');

    const waiting = startDataFor(request, { ...host, signingSecret: '' }).intoPage(builtPage());
    await vi.advanceTimersByTimeAsync(1500);

    const names = Object.keys((await answersIn(await waiting))?.visitors ?? {});
    expect(names.some((name) => name.startsWith('rpc/landing_classics_count'))).toBe(true);
    expect(names.some((name) => name.startsWith('rpc/landing_page '))).toBe(false);
    expect(names.some((name) => name.startsWith('rpc/about_cover_wall'))).toBe(false);
  });

  it('come in the last lines, after the page itself has left (S1-E4-12, Read got slower)', async () => {
    vi.useFakeTimers();
    vi.stubGlobal('fetch', () => new Promise(() => undefined));
    const unsigned = { ...host, signingSecret: '' };

    // No time passes on the fake clock: the page is there although no read has ended.
    const page = await startDataFor(pageRequest('/discover'), unsigned).intoPage(builtPage());
    const reader = (page.body as ReadableStream<Uint8Array>).getReader();
    const nextPart = async () => new TextDecoder().decode((await reader.read()).value);
    expect(await nextPart()).toBe('<html><head></head><body>');

    const rest = nextPart();
    await vi.advanceTimersByTimeAsync(1500);
    expect(await rest).toMatch(
      /^<nav id="start-links">.*<\/nav>\s*<script .*id="start-data">.*<\/script>\s*<\/body><\/html>$/,
    );
  });

  it('send a question the page and the app both ask only once', async () => {
    const database = vi.fn(async () => Response.json([]));
    vi.stubGlobal('fetch', database);
    const run = startDataFor(pageRequest('/c/write'), host);

    const readAgain = run.settings.fetch?.('https://database.example/rest/v1/rpc/landing_page', {
      method: 'POST',
      body: '{"page_slug":"write"}',
    });
    await Promise.all([readAgain, run.intoPage(builtPage())]);

    const addresses = database.mock.calls.map((call: unknown[]) => String(call[0]));
    expect(addresses.filter((address) => address.endsWith('landing_page'))).toHaveLength(1);
  });

  it('leave every other page, a missing page and a site without a database as they are', async () => {
    vi.stubGlobal('fetch', vi.fn());
    const other = startDataFor(pageRequest('/legal/terms'), host);
    expect(await answersIn(await other.intoPage(builtPage()))).toBeNull();
    const missing = Promise.resolve(
      new Response('<head></head>', { status: 404, headers: { 'Content-Type': 'text/html' } }),
    );
    const story = startDataFor(pageRequest('/s/gone'), host);
    expect(await answersIn(await story.intoPage(missing))).toBeNull();
    const unset = { supabaseUrl: '', anonKey: '' };
    const page = await startDataFor(pageRequest('/'), unset).intoPage(builtPage());
    expect(await answersIn(page)).toBeNull();
  });

  it('know a page by its address without its language', () => {
    const targetsOf = (path: string) =>
      startReadsFor({ path, language: 'en', country: 'RO' }).map((read) => read.target);
    expect(targetsOf('/s/a-story')).toContain('rpc/get_story_page');
    expect(targetsOf('/help/')).toContain('rpc/website_places');
    expect(targetsOf('/s/a-story/2')).toEqual([]);
  });

  it.each(listQuestionCases)(
    '$path$query in $language asks what the screen asks (S1-E5-39)',
    ({ path, query, language, question }) => {
      const listPage = pageFromSearch(new URLSearchParams(query));
      const reads = startReadsFor({ path, language, country: null, listPage });
      const lists = reads.filter((read) => read.target === 'rpc/browse_stories');
      expect(lists.map((read) => read.body)).toEqual([question]);
    },
  );

  it.each([
    ['sv', 'en'],
    ['en', 'en'],
    ['ro', 'ro'],
  ])(
    "bring the Classics shelves of a page in %s in '%s', the chip it opens on (S1-E20-12)",
    (language, chip) => {
      const reads = startReadsFor({ path: '/classics', language, country: null });
      const shelves = reads
        .filter((read) => read.target === 'rpc/browse_stories')
        .map(({ body }) => [
          body?.category_slug ?? body?.story_length,
          body?.language,
          body?.page_size,
        ]);
      // The first shelf shows its own 20 books; the lower ones lose some to it and ask for more.
      expect(shelves).toEqual([
        [undefined, chip, 21],
        ['poetry', chip, 50],
        ['plays', chip, 50],
        ['short', chip, 50],
      ]);
      const passage = reads.find((read) => read.target === 'rpc/landing_passage');
      expect(passage?.body).toEqual({ wanted_language: chip });
    },
  );

  it.each([
    ['a country with members', 'RO', { popular_in: 'RO' }],
    ['any other country', 'SE', {}],
  ])("bring Read's Popular row for %s as the app asks for it", async (_, country, extra) => {
    const popular: unknown[] = [];
    vi.stubGlobal('fetch', async (address: string, options?: RequestInit) => {
      if (address.endsWith('countries_with_members')) return Response.json(['RO', 'US']);
      const body = typeof options?.body === 'string' ? options.body : '{}';
      if (body.includes('"popular"')) popular.push(JSON.parse(body));
      return Response.json([]);
    });
    const visitor = { ...host, cloudflareCountry: country };

    await startDataFor(pageRequest('/discover'), visitor).intoPage(builtPage()).then(answersIn);

    const row = { list_kind: 'popular', language: 'en', page_size: 21, page_offset: 0 };
    expect(popular).toEqual([{ ...row, ...extra }]);
  });

  it("are read in the address's language, else the browser's, else English", () => {
    const languageOf = (path: string, accepted: string) =>
      likelyLanguageOf(
        new Request(`https://site.example${path}`, { headers: { 'Accept-Language': accepted } }),
      );
    expect(languageOf('/ro/help', 'en-GB')).toBe('ro');
    // A page with one address takes the language the server kept in the query (S1-E18-44).
    expect(languageOf('/classics?lang=sv&open-in=sv', 'en-GB')).toBe('sv');
    expect(languageOf('/classics?lang=sv', 'en-GB')).toBe('en');
    expect(languageOf('/help', 'ro-RO,ro;q=0.9,en;q=0.8')).toBe('ro');
    expect(languageOf('/help', 'fr-FR,en;q=0.8')).toBe('fr');
    expect(languageOf('/', 'no, en;q=0.8')).toBe('nb');
    expect(languageOf('/help', 'nl-NL,en;q=0.8')).toBe('en');
    expect(languageOf('/help', '')).toBe('en');
    // A page that exists in two languages only says so.
    const german = new Request('https://site.example/', {
      headers: { 'Accept-Language': 'de,ro' },
    });
    expect(likelyLanguageOf(german, ['en', 'ro'])).toBe('ro');
  });
});

describe('a writing guide comes with its page (S1-E5-46)', () => {
  const targetsOf = (path: string) =>
    startReadsFor({ path, language: 'de', country: 'RO' }).map((read) => read.target);

  it('asks for the guide, the cards, the areas and the authors', () => {
    const reads = startReadsFor({
      path: '/guides/start/some-guide',
      language: 'de',
      country: null,
    });
    expect(reads.find((read) => read.target === 'rpc/guide_by_address')?.body).toEqual({
      guide_address: 'some-guide',
      wanted_language: 'de',
    });
    expect(targetsOf('/guides/start/some-guide')).toContain('rpc/guide_cards');
  });

  it('asks for no guide on an area’s or an author’s page', () => {
    expect(targetsOf('/guides/start')).not.toContain('rpc/guide_by_address');
    expect(targetsOf('/guides/authors/robert')).not.toContain('rpc/guide_by_address');
  });
});

describe('the pages that go out without the answers', () => {
  const noDocument = { 'User-Agent': browserHeaders['User-Agent'] };
  const noName = { 'Sec-Fetch-Dest': 'document' };
  const named = (name: string) => ({ ...browserHeaders, 'User-Agent': name });

  it.each([
    ['a search robot', named('Mozilla/5.0 (compatible; Googlebot/2.1)')],
    ['an assistant that opens a link', named('Mozilla/5.0; compatible; ChatGPT-User/1.0')],
    ['a link preview', named('WhatsApp/2.24')],
    ['a request without a name', noName],
    ['a request that is not a browser opening a page', noDocument],
  ])('%s gets a page with its links alone, with no extra read', async (_who, headers) => {
    const database = vi.fn(async () => Response.json([]));
    vi.stubGlobal('fetch', database);

    const run = startDataFor(pageRequest('/c/about', headers), host);
    const html = await (await run.intoPage(builtPage())).text();

    expect(html).toContain('<a href="/discover">');
    expect(html).not.toContain('start-data');
    expect(database).not.toHaveBeenCalled();
    // The page's own title and words still come from the database.
    await run.settings.fetch?.('https://database.example/rest/v1/rpc/get_link_preview');
    expect(database).toHaveBeenCalledTimes(1);
  });

  it('a page speed test gets what a person gets', async () => {
    vi.stubGlobal('fetch', async () => Response.json([]));
    const lighthouse = named(`${browserHeaders['User-Agent']} Chrome-Lighthouse`);
    const page = await startDataFor(pageRequest('/', lighthouse), host).intoPage(builtPage());
    expect(await answersIn(page)).not.toBeNull();
  });

  it('everyone, for a minute after a database that did not answer', async () => {
    // The clock is ours; setImmediate stays real, because signing the country takes real time that a
    // fake clock can't wait for.
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'Date'] });
    const database = vi.fn(() => new Promise<Response>(() => undefined));
    vi.stubGlobal('fetch', database);
    /** Waits until the page's reads have left: the database was asked more often than this. */
    const untilAskedMoreThan = async (times: number) => {
      while (database.mock.calls.length <= times) {
        await new Promise((resolve) => setImmediate(resolve));
      }
      await new Promise((resolve) => setImmediate(resolve));
    };

    // Step 1: the first page waits its second and a half and goes out without answers.
    const first = startDataFor(pageRequest('/c/about'), host).intoPage(builtPage());
    await untilAskedMoreThan(0);
    await vi.advanceTimersByTimeAsync(1500);
    expect((await first).status).toBe(200);
    // Step 2: the next page asks nothing.
    const asked = database.mock.calls.length;
    await vi.advanceTimersByTimeAsync(59_000);
    await startDataFor(pageRequest('/c/about'), host).intoPage(builtPage());
    expect(database.mock.calls.length).toBe(asked);
    // Step 3: after the minute the server tries again.
    await vi.advanceTimersByTimeAsync(1_000);
    const later = startDataFor(pageRequest('/c/about'), host).intoPage(builtPage());
    await untilAskedMoreThan(asked);
    await vi.advanceTimersByTimeAsync(1500);
    await later;
    expect(database.mock.calls.length).toBeGreaterThan(asked);
  });
});
