/**
 * Tests for the IndexNow submission (bundle INDEXNOW-1): it sends exactly the sitemap's
 * addresses, only the recently changed ones on a daily run, in batches IndexNow accepts.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

import {
  BATCH_SIZE,
  addressesIn,
  addressesToRemember,
  addressesToSend,
  batchesOf,
  filesInIndex,
  newestFirst,
  notYetSent,
  sentLogLine,
  twoDaysBefore,
} from './indexnow-submit';

const sitemap = `<?xml version="1.0"?><urlset>
<url><loc>https://example.test/discover</loc><lastmod>2026-12-11</lastmod></url>
<url><loc>https://example.test/s/old?a=1&amp;b=2</loc><lastmod>2026-11-01</lastmod></url>
<url><loc>https://example.test/ro/ro/help</loc></url>
</urlset>`;

describe('addressesIn', () => {
  it('reads each address with its day, unescaping "&amp;"', () => {
    expect(addressesIn(sitemap)).toEqual([
      { url: 'https://example.test/discover', changedOn: '2026-12-11' },
      { url: 'https://example.test/s/old?a=1&b=2', changedOn: '2026-11-01' },
      { url: 'https://example.test/ro/ro/help', changedOn: null },
    ]);
  });

  it('reads the files of a sitemap index', () => {
    const index =
      '<sitemapindex><sitemap><loc>https://example.test/sitemaps/1.xml</loc></sitemap></sitemapindex>';
    expect(addressesIn(index)).toEqual([
      { url: 'https://example.test/sitemaps/1.xml', changedOn: null },
    ]);
  });
});

describe('filesInIndex', () => {
  it('stops when the site answers with a page instead of the sitemap (S1-E1-23)', () => {
    expect(() => filesInIndex('<!doctype html><title>The site</title>')).toThrow('names no file');
  });
});

describe('addressesToSend', () => {
  it('keeps every address on a full run', () => {
    expect(addressesToSend(addressesIn(sitemap), null)).toHaveLength(3);
  });

  it('sends only addresses changed on or after the day on a daily run', () => {
    expect(addressesToSend(addressesIn(sitemap), '2026-12-09').map((a) => a.url)).toEqual([
      'https://example.test/discover',
    ]);
  });
});

describe('notYetSent', () => {
  const page = { url: 'https://example.test/discover', changedOn: '2026-12-11' };

  it('leaves out a page an earlier run sent with the same day', () => {
    expect(notYetSent([page], new Set([sentLogLine(page)]))).toEqual([]);
  });

  it('sends a page again once it changes on a later day', () => {
    const changed = { ...page, changedOn: '2026-12-12' };
    expect(notYetSent([changed], new Set([sentLogLine(page)]))).toEqual([changed]);
  });
});

describe('a run that sends only the newest (S1-E1-23)', () => {
  const older = { url: 'https://example.test/s/older', changedOn: '2026-12-24' };
  const newer = { url: 'https://example.test/s/newer', changedOn: '2026-12-26' };
  const between = { url: 'https://example.test/s/between', changedOn: '2026-12-25' };

  it('sends the latest changes first and lets the rest wait', () => {
    expect(newestFirst([older, newer, between], 2)).toEqual([newer, between]);
  });

  it('remembers what was sent before and now, never what still waits', () => {
    const sentBefore = new Set([sentLogLine(between)]);
    expect(addressesToRemember([older, newer, between], sentBefore, [newer])).toEqual([
      between,
      newer,
    ]);
  });

  it('sends a waiting address on the next run', () => {
    const remembered = addressesToRemember([older, newer], new Set(), [newer]);
    expect(notYetSent([older, newer], new Set(remembered.map(sentLogLine)))).toEqual([older]);
  });
});

describe('batchesOf', () => {
  it('never puts more than 10,000 addresses in one batch', () => {
    const urls = Array.from(
      { length: BATCH_SIZE * 2 + 5 },
      (_, index) => `https://example.test/${index}`,
    );
    expect(batchesOf(urls).map((batch) => batch.length)).toEqual([BATCH_SIZE, BATCH_SIZE, 5]);
  });
});

describe('the key and the default day', () => {
  it('keeps a key IndexNow accepts in public/indexnow-key.txt', () => {
    const keyPath = fileURLToPath(new URL('../public/indexnow-key.txt', import.meta.url));
    expect(readFileSync(keyPath, 'utf8').trim()).toMatch(/^[a-zA-Z0-9-]{8,128}$/);
  });

  it('starts a daily run two days back', () => {
    expect(twoDaysBefore(new Date('2026-12-11T06:00:00Z'))).toBe('2026-12-09');
  });
});
