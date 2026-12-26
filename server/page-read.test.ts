/**
 * Unit tests for how long a page waits for the database (server/page-read.ts, S1-E1-05): a database
 * that never answers holds back no page, isn't taken for "no such page", and gives crawlers a 503
 * instead of an empty sitemap; and no page file reads without the limit.
 */
import { globSync, readFileSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { join } from 'node:path';

import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import {
  fetchLinkPreview,
  handleSharedLink,
  type DatabaseSettings,
  type LinkPreview,
} from './link-preview.ts';
import { readForPage } from './page-read.ts';
import { databaseSitemapHost, handleSitemapFiles } from './sitemap.ts';
import { startDataFor } from './start-data.ts';
import { fetchWebsiteHead, fetchWebsiteMarkets, handleWebsitePage } from './website-head.ts';

/** The page files whose reads a visitor waits for. */
const pageFiles = [
  'author-head',
  'book-contents-html',
  'chapter-text-html',
  'guide-head',
  'join-head',
  'landing-preview',
  'legal-head',
  'link-preview',
  'list-page-head',
  'profile-head',
  'sample-atlas-head',
  'saved-search-head',
  'series-head',
  'shared-passage',
  'space-head',
  'story-more-links',
  'website-head',
];

const html =
  '<html lang="en"><head><title>Site</title></head><body><div id="root"></div></body></html>';
const fetchIndexHtml = () => Promise.resolve(new Response(html));
const realTimeout = AbortSignal.timeout.bind(AbortSignal);
let silentServer: Server;

/** The settings of a database that never answers, for a page that waits 80 milliseconds. */
function silentDatabase(): DatabaseSettings {
  const { port } = silentServer.address() as AddressInfo;
  return { supabaseUrl: `http://127.0.0.1:${port}`, anonKey: 'anon', giveUp: realTimeout(80) };
}

beforeEach(async () => {
  // A server on this computer that takes every request and never answers one.
  silentServer = createServer(() => undefined);
  await new Promise<void>((resolve) => silentServer.listen(0, '127.0.0.1', resolve));
  vi.spyOn(console, 'warn').mockImplementation(() => undefined);
});

afterEach(() => {
  vi.restoreAllMocks();
  silentServer.closeAllConnections();
  silentServer.close();
});

describe('a database that never answers', () => {
  it('ends every read of one page at the same moment', async () => {
    const settings = silentDatabase();
    const address = `${settings.supabaseUrl}/rest/v1/rpc/any`;
    await expect(readForPage(settings, address)).rejects.toThrow();
    // The time is up for the whole page, so the next read doesn't start a wait of its own.
    const startedAt = performance.now();
    await expect(readForPage(settings, address)).rejects.toThrow();
    expect(performance.now() - startedAt).toBeLessThan(50);
  });

  it('lets the home page go out as it is, kept by no cache', async () => {
    const settings = silentDatabase();
    const answer = await handleWebsitePage(new Request('http://localhost/'), {
      fetchIndexHtml,
      findHead: (address, place) => fetchWebsiteHead(settings, address, place),
      findMarkets: () => fetchWebsiteMarkets(settings),
      cloudflareCountry: undefined,
    });
    expect(answer.status).toBe(200);
    expect(answer.headers.get('Cache-Control')).toBe('no-store');
    expect(answer.headers.get('X-Robots-Tag')).toBeNull();
    expect(await answer.text()).toBe(html);
  });

  it('lets the home page go out too when its first screen shares those reads (SPEED-2)', async () => {
    // The page sets its own waiting time here; the test makes it short.
    vi.spyOn(AbortSignal, 'timeout').mockImplementation(() => realTimeout(80));
    const { supabaseUrl, anonKey } = silentDatabase();
    // A browser opening the page: a robot's page makes no first reads (start-data-gate.ts).
    const request = new Request('http://localhost/', {
      headers: { 'User-Agent': 'Mozilla/5.0 Safari/605.1.15', 'Sec-Fetch-Dest': 'document' },
    });
    const { settings, intoPage } = startDataFor(request, { supabaseUrl, anonKey });
    const answer = await intoPage(
      handleWebsitePage(request, {
        fetchIndexHtml,
        findHead: (address, place) => fetchWebsiteHead(settings, address, place),
        findMarkets: () => fetchWebsiteMarkets(settings),
        cloudflareCountry: undefined,
      }),
    );
    expect(answer.status).toBe(200);
    expect(answer.headers.get('Cache-Control')).toBe('no-store');
    expect(answer.headers.get('X-Robots-Tag')).toBeNull();
  });

  it('lets a story go out without its title and without noindex', async () => {
    const settings = silentDatabase();
    const answer = await handleSharedLink(new Request('http://localhost/s/a-story'), {
      fetchIndexHtml,
      findPreview: (address): Promise<LinkPreview | null> => fetchLinkPreview(settings, address),
    });
    expect(answer.status).toBe(200);
    expect(answer.headers.get('Cache-Control')).toBe('no-store');
    expect(answer.headers.get('X-Robots-Tag')).toBeNull();
    expect(await answer.text()).toBe(html);
  });

  it('gives a crawler a 503 for the sitemap, never an empty list', async () => {
    // Crawler files have a longer limit of their own; the test makes it short.
    vi.spyOn(AbortSignal, 'timeout').mockImplementation(() => realTimeout(80));
    const host = databaseSitemapHost(silentDatabase());
    for (const path of ['/sitemap.xml', '/sitemaps/1.xml']) {
      const answer = await handleSitemapFiles(new Request(`http://localhost${path}`), host);
      expect(answer?.status).toBe(503);
      expect(await answer?.text()).toBe('');
    }
  });
});

describe('the page files', () => {
  it.each(pageFiles)('%s reads the database only with the limit', (name) => {
    const source = readFileSync(join(import.meta.dirname, `${name}.ts`), 'utf8');
    expect(source).toContain('await readForPage(');
    expect(source).not.toMatch(/\bfetch\(/);
  });

  it('get one waiting time from every page address', () => {
    const functionsFolder = join(import.meta.dirname, '../functions');
    const withoutLimit = globSync('**/*.ts', { cwd: functionsFolder })
      .filter((path) => !path.startsWith('api/') && !/sitemap|robots|llms/.test(path))
      .filter((path) => {
        const source = readFileSync(join(functionsFolder, path), 'utf8');
        return source.includes('supabaseUrl: ') && !source.includes('giveUp: pageReadLimit()');
      });
    expect(withoutLimit).toEqual([]);
  });
});
