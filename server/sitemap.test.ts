/**
 * Tests for the sitemap and the robots file (story S1-E11-38; bundle SEO-1c; the index of sitemap
 * files, SITEMAP-1).
 */
import { describe, expect, it } from 'vitest';

import { forwardOfMovedPage } from '../src/features/guides/lib/movedHelpPages';
import { englishAddressForward, olderAddressForward } from '../src/lib/websitePlace';
import {
  aiCrawlerNames,
  aiTrainingCrawlerNames,
  handleSitemapFiles,
  isPreviewHost,
  robotsTxt,
  ROBOTS_LONGEST_BYTES,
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

  it('lists each app page in English and then in Romanian under /ro (LANG-2)', () => {
    const xml = sitemapXml(
      [
        { path: '/discover/g/romance', changed_on: '2026-12-17' },
        { path: '/s/statia-meteo', changed_on: null },
      ],
      'https://example.test',
    );
    expect(xml).toContain('<loc>https://example.test/discover/g/romance</loc>');
    expect(xml).toContain('<loc>https://example.test/ro/discover/g/romance</loc>');
    // A story page has one address; it gets no copy.
    expect(xml).not.toContain('/ro/s/statia-meteo');
  });

  it('lists the pages under the names page only in the languages the database names (S1-E3-28)', () => {
    const xml = sitemapXml(
      [
        { path: '/character-names', changed_on: null },
        { path: '/character-names/swedish', changed_on: null },
        { path: '/ro/character-names/swedish', changed_on: null },
        { path: '/character-names/welsh', changed_on: null },
        { path: '/character-last-names', changed_on: null },
        { path: '/character-last-names/swedish', changed_on: null },
      ],
      'https://example.test',
      ['en', 'ro', 'sv'],
    );
    const paths = [...xml.matchAll(/<loc>https:\/\/example\.test([^<]*)<\/loc>/g)].map(
      (match) => match[1],
    );
    // The main page exists in every language. A page under it gets no copy and is listed once.
    expect(paths).toEqual([
      '/character-names',
      '/ro/character-names',
      '/sv/character-names',
      '/character-names/swedish',
      '/ro/character-names/swedish',
      '/character-names/welsh',
      '/character-last-names',
      '/ro/character-last-names',
      '/sv/character-last-names',
      '/character-last-names/swedish',
    ]);
  });

  it('lists the final address of each website page, once, never one that forwards (S1-E11-62)', () => {
    const xml = sitemapXml(
      [
        { path: '/', changed_on: '2026-11-11' },
        { path: '/ro/en', changed_on: '2026-12-23' },
        { path: '/ro/ro', changed_on: '2026-12-23' },
        { path: '/ro/en/guides/start', changed_on: null },
        { path: '/ro/ro/guides/start', changed_on: null },
        { path: '/ro/en/help/first-story-1-first-chapter', changed_on: null },
      ],
      'https://example.test',
    );
    const paths = [...xml.matchAll(/<loc>https:\/\/example\.test([^<]*)<\/loc>/g)].map(
      (match) => match[1] ?? '',
    );
    expect(paths).toEqual([
      '/',
      '/ro',
      '/guides/start',
      '/ro/guides/start',
      '/guides/start/your-first-chapter',
    ]);
    // The home page keeps the later of its two days.
    expect(xml).toContain('<loc>https://example.test/</loc><lastmod>2026-12-23</lastmod>');
    // None of them would send a search engine on to another address.
    const forwards = paths.filter(
      (path) =>
        (olderAddressForward(path) ?? englishAddressForward(path) ?? forwardOfMovedPage(path)) !==
        null,
    );
    expect(forwards).toEqual([]);
  });

  it('leaves out a page that rests, in every form of its address (S1-E20-19)', () => {
    const xml = sitemapXml(
      [
        { path: '/c/apps', changed_on: null },
        { path: '/ro/ro/c/apps', changed_on: '2026-12-31' },
        { path: '/c/partners', changed_on: null },
      ],
      'https://example.test',
    );
    expect(xml).toContain('<loc>https://example.test/c/partners</loc>');
    expect(xml).not.toContain('/c/apps');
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

/** Made-up classics, each address ending in six characters as the database makes them. */
function manyClassics(howMany: number): string[] {
  return Array.from(
    { length: howMany },
    (_, index) => `a-classic-with-a-name-c${String(index).padStart(5, '0')}`,
  );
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

  it('lets AI search crawlers read every page search engines read but writers’ chapters (GEO-1, GEO-1b)', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    for (const crawler of [
      'OAI-SearchBot',
      'Claude-SearchBot',
      'PerplexityBot',
      'meta-webindexer',
      'KeenableBot',
    ]) {
      const group = groupFor(text, crawler);
      // Closed: a writer's chapters, private screens and a space's member-only tools. Adult
      // profiles are open (an under-18's answers noindex on its own).
      expect(group).toContain('Disallow: /s/*/');
      expect(group).not.toContain('Disallow: /u/');
      expect(group).toContain('Disallow: /staff');
      expect(group).toContain('Disallow: /library');
      expect(group).toContain('Disallow: /spaces/new');
      // Open: no catch-all, so the home page, landing pages, help, guides, story pages, Discover
      // and the forums are readable; reading lists aren't opened again for them.
      expect(group).not.toContain('Disallow: /');
      expect(group).not.toContain('Allow: /library/lists/');
    }
  });

  it('keeps AI search crawlers to the first part of a story list, search engines read them all (S1-E5-35)', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    expect(groupFor(text, 'Claude-SearchBot')).toContain('Disallow: /*?page=');
    expect(groupFor(text, '*')).not.toContain('Disallow: /*?page=');
  });

  it('opens every classic’s chapters to AI search and training crawlers alike (GEO-1)', () => {
    const text = robotsTxt('https://example.test', 'example.test', ['amintiri-din-copilarie']);
    expect(groupFor(text, 'OAI-SearchBot')).toContain('Allow: /s/amintiri-din-copilarie/');
    for (const crawler of ['GPTBot', 'ClaudeBot', 'CCBot']) {
      const rules = groupFor(text, crawler).filter((line) => !line.startsWith('User-agent:'));
      expect(rules).toEqual([
        'Allow: /s/amintiri-din-copilarie/',
        'Disallow: /s/*/',
        'Allow: /s/',
        'Disallow: /',
      ]);
    }
  });

  it('keeps crawlers that only collect AI training data to story front pages and the classics (LEGAL-1, GEO-1b)', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    for (const crawler of [
      'GPTBot',
      'ClaudeBot',
      'Google-Extended',
      'CCBot',
      'Applebot-Extended',
      'ElevenlabsCrawler',
      'MirendilBot',
    ]) {
      const rules = groupFor(text, crawler).filter((line) => !line.startsWith('User-agent:'));
      // /s/<story> is open (Allow: /s/ beats Disallow: /); its chapters are closed (the longer
      // Disallow: /s/*/ wins); everything else, profiles included, is closed.
      expect(rules).toEqual(['Disallow: /s/*/', 'Allow: /s/', 'Disallow: /']);
    }
  });

  it('drops the training crawlers’ classic lines before the file grows past what crawlers read', () => {
    // 15,000 classics would pass the limit with both groups' lines.
    const slugs = manyClassics(15_000);
    const text = robotsTxt('https://example.test', 'example.test', slugs);
    expect(new TextEncoder().encode(text).length).toBeLessThanOrEqual(ROBOTS_LONGEST_BYTES);
    expect(groupFor(text, 'OAI-SearchBot')).toContain('Allow: /s/*c14999/');
    const training = groupFor(text, 'GPTBot').filter((line) => !line.startsWith('User-agent:'));
    expect(training).toEqual(['Disallow: /s/*/', 'Allow: /s/', 'Disallow: /']);
    expect(text).toContain('Sitemap: https://example.test/sitemap.xml');
  });

  it('stays under what Google reads with 25,000 classics, and closes writers’ chapters in every AI group (S1-E11-56)', () => {
    const text = robotsTxt('https://example.test', 'example.test', manyClassics(25_000));
    expect(new TextEncoder().encode(text).length).toBeLessThan(500 * 1024);
    for (const crawler of [...aiCrawlerNames, ...aiTrainingCrawlerNames]) {
      expect(groupFor(text, crawler)).toContain('Disallow: /s/*/');
    }
    // AI search keeps every classic; the training crawlers lose theirs first.
    const opened = groupFor(text, 'OAI-SearchBot').filter((line) => line.startsWith('Allow: /s/*'));
    expect(opened).toHaveLength(25_000);
    expect(groupFor(text, 'GPTBot').join()).not.toContain('Allow: /s/*');
  });

  it('leaves out the last classics, never a closing rule, when even one list is too long (S1-E11-56)', () => {
    const text = robotsTxt('https://example.test', 'example.test', manyClassics(40_000));
    expect(new TextEncoder().encode(text).length).toBeLessThanOrEqual(ROBOTS_LONGEST_BYTES);
    expect(groupFor(text, 'OAI-SearchBot')).toContain('Allow: /s/*c00000/');
    expect(groupFor(text, 'OAI-SearchBot')).not.toContain('Allow: /s/*c39999/');
    expect(groupFor(text, 'OAI-SearchBot')).toContain('Disallow: /s/*/');
  });

  it('names a classic by the six characters its address ends in, or by the whole address (S1-E11-56)', () => {
    const slugs = ['goblin-market-lbd7k2', 'the-raven-classic'];
    const group = groupFor(robotsTxt('https://example.test', 'example.test', slugs), 'GPTBot');
    expect(group).toContain('Allow: /s/*lbd7k2/');
    expect(group).toContain('Allow: /s/the-raven-classic/');
  });

  it('puts the general rules, the sitemap and the training rules before the long list (S1-E11-56)', () => {
    const text = robotsTxt('https://example.test', 'example.test', ['amintiri-din-copilarie']);
    const places = ['User-agent: *', 'Sitemap: ', 'User-agent: GPTBot', 'User-agent: ChatGPT-User'];
    const found = places.map((line) => text.indexOf(line));
    expect(found).not.toContain(-1);
    expect(found).toEqual([...found].sort((first, second) => first - second));
  });

  it('says at the top that text and data mining rights are reserved (EU directive 2019/790, art. 4(3))', () => {
    const text = robotsTxt('https://example.test', 'example.test');
    expect(text.startsWith('# Text and data mining: all rights reserved')).toBe(true);
    expect(text).toContain('/.well-known/tdmrep.json');
    expect(text).toContain('/llms.txt');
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
