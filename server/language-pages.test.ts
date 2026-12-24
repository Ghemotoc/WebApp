/**
 * Tests for the pages behind a language's code (story S1-E18-02): every interface language has its
 * own Cloudflare file, a closed language leads to the plain page, and an open one names itself and is
 * named by the others and by the sitemap. Who runs it: `npm test`.
 */
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

import { appPageLanguages, type AppPageLanguage } from '../src/lib/appPageLanguages';
import { handleAppPage } from './app-page-head';
import { sitemapXml } from './sitemap';

const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** Asks for an address while the given languages are open. */
function openPage(path: string, languages: AppPageLanguage[]): Promise<Response> {
  return handleAppPage(new Request(`https://example.test${path}`), {
    fetchIndexHtml: async () => new Response(indexHtml),
    findOpenLanguages: async () => languages,
  });
}

describe('the pages behind a language', () => {
  it.each(appPageLanguages.filter((language) => language !== 'en'))(
    '%s has a file that makes Cloudflare run its pages',
    (language) => {
      const file = join(import.meta.dirname, '..', 'functions', language, '[[path]].ts');
      expect(existsSync(file)).toBe(true);
    },
  );

  it('a closed language leads to the plain page, for now and with the same filters', async () => {
    const response = await openPage('/sv/discover?sort=new', ['en', 'ro']);
    expect(response.status).toBe(302);
    expect(response.headers.get('Location')).toBe('/discover?sort=new');
  });

  it('no page names a closed language', async () => {
    const html = await (await openPage('/discover', ['en', 'ro'])).text();
    expect(html).toContain('hreflang="ro"');
    expect(html).not.toContain('hreflang="sv"');
  });

  it('an open language names its own address, and the English page names it', async () => {
    const own = await (await openPage('/sv/discover', ['en', 'ro', 'sv'])).text();
    expect(own).toContain('<html lang="sv">');
    expect(own).toContain('<link rel="canonical" href="https://example.test/sv/discover">');
    const english = await (await openPage('/discover', ['en', 'ro', 'sv'])).text();
    expect(english).toContain('hreflang="sv" href="https://example.test/sv/discover"');
  });

  it('the sitemap lists a page in the open languages only', () => {
    const entries = [{ path: '/discover', changed_on: null }];
    const open = sitemapXml(entries, 'https://example.test', ['en', 'ro', 'sv']);
    expect(open).toContain('<loc>https://example.test/sv/discover</loc>');
    expect(open).not.toContain('/da/discover');
    expect(sitemapXml(entries, 'https://example.test')).not.toContain('/sv/discover');
  });
});
