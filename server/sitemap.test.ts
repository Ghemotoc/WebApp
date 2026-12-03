/**
 * Tests for the sitemap and the robots file (story S1-E11-38; bundle SEO-1c; the index of sitemap
 * files, SITEMAP-1).
 */
import { describe, expect, it } from 'vitest';

import {
  handleSitemapFiles,
  isPreviewHost,
  robotsTxt,
  sitemapIndexXml,
  sitemapPageFrom,
  sitemapXml,
  type SitemapEntry,
  type SitemapHost,
} from './sitemap';

/** A few addresses as sitemap_file() answers them. */
const entries: SitemapEntry[] = [
  { path: '/', changed_on: '2026-11-11' },
  { path: '/help', changed_on: null },
  { path: '/s/statia-meteo', changed_on: '2026-11-02' },
];

describe('sitemapXml', () => {
  it('lists every address on the request’s own origin, with the day it changed when known', () => {
    const xml = sitemapXml(entries, 'https://example.test');
    expect(xml).toContain('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');
    expect(xml).toContain(
      '<url><loc>https://example.test/</loc><lastmod>2026-11-11</lastmod></url>',
    );
    expect(xml).toContain('<url><loc>https://example.test/help</loc></url>');
    expect(xml).toContain('<loc>https://example.test/s/statia-meteo</loc>');
  });

  it('escapes what XML can’t hold as it is', () => {
    expect(sitemapXml([{ path: '/c/a&b', changed_on: null }], 'https://example.test')).toContain(
      '<loc>https://example.test/c/a&amp;b</loc>',
    );
  });
});

/** The lines of one group: from the line naming the crawler to the next blank line. */
function groupFor(text: string, crawler: string): string[] {
  const groups = text.split('\n\n').map((group) => group.split('\n'));
  return groups.find((lines) => lines.includes(`User-agent: ${crawler}`)) ?? [];
}

describe('robotsTxt', () => {
  it('keeps crawlers out of private screens and points to the sitemap', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    expect(text).toContain('User-agent: *');
    expect(text).toContain('Disallow: /staff');
    expect(text).toContain('Disallow: /write');
    expect(text).toContain('Disallow: /settings');
    expect(text).toContain('Sitemap: https://example.test/sitemap.xml');
  });

  it('lets search engines read stories, chapters and a public reading list (GROWTH-3 and 4)', () => {
    const general = groupFor(robotsTxt('https://example.test', 'example.test'), '*');
    expect(general).not.toContain('Disallow: /s/');
    expect(general).not.toContain('Disallow: /s/*/');
    expect(general).toContain('Allow: /library/lists/');
    expect(general).toContain('Disallow: /library');
    expect(general).toContain('Disallow: /spaces/*/settings');
    expect(general).not.toContain('Disallow: /forums');
  });

  it('lets AI search crawlers read story pages, Discover, the forums and the guides, and nothing else (GROWTH-4, GUIDES-3)', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    for (const crawler of ['OAI-SearchBot', 'Claude-SearchBot', 'PerplexityBot']) {
      const group = groupFor(text, crawler);
      expect(group).toContain('Allow: /s/');
      expect(group).toContain('Disallow: /s/*/');
      expect(group).toContain('Allow: /discover');
      expect(group).toContain('Allow: /forums');
      expect(group).toContain('Allow: /spaces/');
      expect(group).toContain('Allow: /*/*/guides');
      expect(group).toContain('Disallow: /staff');
      expect(group).toContain('Disallow: /spaces/new');
      expect(group.at(-1)).toBe('Disallow: /');
    }
  });

  it('keeps crawlers that only collect AI training data out of everything (LEGAL-1)', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    for (const crawler of [
      'GPTBot',
      'ClaudeBot',
      'Google-Extended',
      'CCBot',
      'Applebot-Extended',
    ]) {
      const rules = groupFor(text, crawler).filter((line) => !line.startsWith('User-agent:'));
      expect(rules).toEqual(['Disallow: /']);
    }
  });

  it('says at the top that text and data mining rights are reserved (EU directive 2019/790, art. 4(3))', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    expect(text.startsWith('# Text and data mining: all rights reserved')).toBe(true);
    expect(text).toContain('/.well-known/tdmrep.json');
  });

  it('keeps every crawler out of a pull request’s preview copy', () => {
    expect(isPreviewHost('abc123.project.pages.dev')).toBe(true);
    expect(isPreviewHost('project.pages.dev')).toBe(false);
    expect(robotsTxt('https://abc123.project.pages.dev', 'abc123.project.pages.dev')).toBe(
      'User-agent: *\nDisallow: /\n',
    );
  });
});

/** A database stand-in with two sitemap files; each read can be made to fail. */
function hostWith(overrides: Partial<SitemapHost> = {}): SitemapHost {
  return {
    findFiles: async () => [
      { page: 1, changed_on: '2026-11-28' },
      { page: 2, changed_on: null },
    ],
    findFile: async (page) => (page === 1 ? entries : []),
    findClassicSlugs: async () => ['amintiri-din-copilarie'],
    ...overrides,
  };
}

/** A read that fails, as when the database can't be reached. */
async function offline(): Promise<never> {
  throw new Error('offline');
}

describe('sitemapIndexXml', () => {
  it('points to each sitemap file on the request’s own origin (SITEMAP-1)', () => {
    const xml = sitemapIndexXml(
      [
        { page: 1, changed_on: '2026-11-28' },
        { page: 2, changed_on: null },
      ],
      'https://example.test',
    );
    expect(xml).toContain('<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');
    expect(xml).toContain(
      '<sitemap><loc>https://example.test/sitemaps/1.xml</loc><lastmod>2026-11-28</lastmod></sitemap>',
    );
    expect(xml).toContain('<sitemap><loc>https://example.test/sitemaps/2.xml</loc></sitemap>');
  });
});

describe('sitemapPageFrom', () => {
  it('reads the file number from a sitemap file’s address and nothing else', () => {
    expect(sitemapPageFrom('/sitemaps/3.xml')).toBe(3);
    expect(sitemapPageFrom('/sitemaps/0.xml')).toBeNull();
    expect(sitemapPageFrom('/sitemaps/abc.xml')).toBeNull();
    expect(sitemapPageFrom('/sitemap.xml')).toBeNull();
  });
});

describe('handleSitemapFiles', () => {
  it('answers /sitemap.xml with the index of sitemap files', async () => {
    const response = await handleSitemapFiles(
      new Request('https://example.test/sitemap.xml'),
      hostWith(),
    );
    expect(response?.headers.get('Content-Type')).toBe('application/xml; charset=utf-8');
    expect(await response?.text()).toContain('<loc>https://example.test/sitemaps/2.xml</loc>');
  });

  it('answers a sitemap file with its addresses, and 404 past the end', async () => {
    const first = await handleSitemapFiles(
      new Request('https://example.test/sitemaps/1.xml'),
      hostWith(),
    );
    expect(await first?.text()).toContain('<loc>https://example.test/s/statia-meteo</loc>');
    const past = await handleSitemapFiles(
      new Request('https://example.test/sitemaps/9.xml'),
      hostWith(),
    );
    expect(past?.status).toBe(404);
  });

  it('asks crawlers to come back later when the database can’t be reached', async () => {
    const index = await handleSitemapFiles(
      new Request('https://example.test/sitemap.xml'),
      hostWith({ findFiles: offline }),
    );
    expect(index?.status).toBe(503);
    expect(index?.headers.get('Retry-After')).toBe('3600');
    const file = await handleSitemapFiles(
      new Request('https://example.test/sitemaps/1.xml'),
      hostWith({ findFile: offline }),
    );
    expect(file?.status).toBe(503);
  });

  it("opens each classic's chapters to AI crawlers, as the database names them (GROWTH-4)", async () => {
    const response = await handleSitemapFiles(
      new Request('https://example.test/robots.txt'),
      hostWith(),
    );
    const group = groupFor((await response?.text()) ?? '', 'OAI-SearchBot');
    expect(group.filter((line) => line === 'Allow: /s/amintiri-din-copilarie/')).toHaveLength(1);
    expect(group).not.toContain('Allow: /s/statia-meteo/');
  });

  it("still answers /robots.txt when the database can't be reached", async () => {
    const response = await handleSitemapFiles(
      new Request('https://example.test/robots.txt'),
      hostWith({ findClassicSlugs: offline }),
    );
    expect(response?.headers.get('Content-Type')).toBe('text/plain; charset=utf-8');
    expect(await response?.text()).toContain('Sitemap: https://example.test/sitemap.xml');
  });

  it('lists nothing on a preview copy and leaves other addresses alone', async () => {
    const preview = await handleSitemapFiles(
      new Request('https://abc.project.pages.dev/sitemap.xml'),
      hostWith(),
    );
    expect(await preview?.text()).not.toContain('<sitemap>');
    const previewFile = await handleSitemapFiles(
      new Request('https://abc.project.pages.dev/sitemaps/1.xml'),
      hostWith(),
    );
    expect(previewFile?.status).toBe(404);
    const other = await handleSitemapFiles(
      new Request('https://example.test/discover'),
      hostWith(),
    );
    expect(other).toBeNull();
  });
});
