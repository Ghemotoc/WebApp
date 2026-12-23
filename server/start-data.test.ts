/**
 * Tests for the answers the server sends along with a page (SPEED-2): what goes in, what is left
 * out, and that the page always goes out whatever the database does.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { startRequestKey, type StartData } from '../src/lib/startDataFormat';

import { likelyLanguageOf, startDataFor, startReadsFor } from './start-data';

const host = {
  supabaseUrl: 'https://database.example',
  anonKey: 'public',
  cloudflareCountry: 'RO',
  signingSecret: 'test-secret',
};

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
});

describe('the answers the server sends along', () => {
  it("hold the first screen's reads, asked as a visitor with the signed country", async () => {
    const database = vi.fn<typeof fetch>(async () => Response.json(['</script>']));
    vi.stubGlobal('fetch', database);
    const request = new Request('https://site.example/c/about');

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

    const page = await startDataFor(new Request('https://site.example/c/about'), canada).intoPage(
      builtPage(),
    );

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
    const request = new Request('https://site.example/c/about');

    const waiting = startDataFor(request, { ...host, signingSecret: '' }).intoPage(builtPage());
    await vi.advanceTimersByTimeAsync(600);

    const names = Object.keys((await answersIn(await waiting))?.visitors ?? {});
    expect(names.some((name) => name.startsWith('rpc/landing_classics_count'))).toBe(true);
    expect(names.some((name) => name.startsWith('rpc/landing_page '))).toBe(false);
    expect(names.some((name) => name.startsWith('rpc/about_cover_wall'))).toBe(false);
  });

  it('send a question the page and the app both ask only once', async () => {
    const database = vi.fn(async () => Response.json([]));
    vi.stubGlobal('fetch', database);
    const run = startDataFor(new Request('https://site.example/c/write'), host);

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
    const other = startDataFor(new Request('https://site.example/legal/terms'), host);
    expect(await answersIn(await other.intoPage(builtPage()))).toBeNull();
    const missing = Promise.resolve(
      new Response('<head></head>', { status: 404, headers: { 'Content-Type': 'text/html' } }),
    );
    const story = startDataFor(new Request('https://site.example/s/gone'), host);
    expect(await answersIn(await story.intoPage(missing))).toBeNull();
    const unset = { supabaseUrl: '', anonKey: '' };
    const page = await startDataFor(new Request('https://site.example/'), unset).intoPage(
      builtPage(),
    );
    expect(await answersIn(page)).toBeNull();
  });

  it('know a page by its address without its language', () => {
    const targetsOf = (path: string) =>
      startReadsFor({ path, language: 'en', country: 'RO' }).map((read) => read.target);
    expect(targetsOf('/s/a-story')).toContain('rpc/get_story_page');
    expect(targetsOf('/help/')).toContain('rpc/website_places');
    expect(targetsOf('/s/a-story/2')).toEqual([]);
  });

  it("are read in the address's language, else the browser's, else English", () => {
    const languageOf = (path: string, accepted: string) =>
      likelyLanguageOf(
        new Request(`https://site.example${path}`, { headers: { 'Accept-Language': accepted } }),
      );
    expect(languageOf('/ro/help', 'en-GB')).toBe('ro');
    expect(languageOf('/help', 'ro-RO,ro;q=0.9,en;q=0.8')).toBe('ro');
    expect(languageOf('/help', 'fr-FR,en;q=0.8')).toBe('en');
    expect(languageOf('/help', '')).toBe('en');
  });
});
