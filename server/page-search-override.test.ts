/**
 * Tests for staff's own search title and description written over a page's automatic ones
 * (bundle SEO-META-1).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  pageLanguageOf,
  withPageSearchOverride,
  withPageSearchWords,
} from './page-search-override';

/** A page as a head handler writes it. */
const handlerPage = [
  '<!doctype html><html lang="ro"><head>',
  '<title data-page-head data-site-name="SiteName">Citește · Povești · SiteName</title>',
  '<meta name="description" content="Automatic words.">',
  '<meta property="og:title" content="Citește">',
  '<meta property="og:description" content="Automatic words.">',
  '<meta name="twitter:title" content="Citește">',
  '<meta name="twitter:description" content="Automatic words.">',
  '</head><body></body></html>',
].join('');

const settings = { supabaseUrl: 'https://db.example', anonKey: 'anon' };

/** Answers the database read with these rows. */
function databaseAnswers(rows: unknown) {
  return vi.spyOn(globalThis, 'fetch').mockResolvedValue(new Response(JSON.stringify(rows)));
}

/** The handler's answer, as a started promise. */
function handlerAnswer(): Promise<Response> {
  return Promise.resolve(
    new Response(handlerPage, { headers: { 'Content-Type': 'text/html; charset=utf-8' } }),
  );
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('withPageSearchWords', () => {
  it("puts staff's title and description into every tag, with the site name filled in", () => {
    const html = withPageSearchWords(
      handlerPage,
      {
        language: 'ro',
        title: 'Citește gratuit · {{productName}}',
        description: 'Cuvinte & mai multe.',
      },
      'SiteName',
    );
    expect(html).toContain(
      '<title data-page-head data-site-name="SiteName">Citește gratuit · SiteName</title>',
    );
    expect(html).toContain('<meta property="og:title" content="Citește gratuit · SiteName">');
    expect(html).toContain('<meta name="twitter:description" content="Cuvinte &amp; mai multe.">');
    expect(html).not.toContain('Automatic words.');
  });

  it('keeps the automatic description when staff wrote only a title', () => {
    const html = withPageSearchWords(
      handlerPage,
      { language: 'ro', title: 'Titlu', description: null },
      'SiteName',
    );
    expect(html).toContain('<meta name="description" content="Automatic words.">');
  });
});

describe('withPageSearchOverride', () => {
  it("uses the words in the page's own language", async () => {
    databaseAnswers([
      { language: 'en', title: 'English title', description: null },
      { language: 'ro', title: 'Titlul românesc', description: null },
    ]);
    const page = await withPageSearchOverride(
      new Request('https://site.example/discover'),
      settings,
      handlerAnswer(),
    );
    expect(await page.text()).toContain('>Titlul românesc</title>');
  });

  it('uses the language the handler names when its page is marked otherwise', async () => {
    databaseAnswers([{ language: 'en', title: 'Join for free', description: null }]);
    const page = await withPageSearchOverride(
      new Request('https://site.example/sign-up'),
      settings,
      handlerAnswer(),
      'en',
    );
    expect(await page.text()).toContain('>Join for free</title>');
  });

  it('leaves the page as it is when the database fails', async () => {
    vi.spyOn(globalThis, 'fetch').mockRejectedValue(new Error('down'));
    const page = await withPageSearchOverride(
      new Request('https://site.example/discover'),
      settings,
      handlerAnswer(),
    );
    expect(await page.text()).toBe(handlerPage);
  });

  it('never reads the database for a page that takes no words', async () => {
    const read = databaseAnswers([]);
    await withPageSearchOverride(
      new Request('https://site.example/help/how-to-report'),
      settings,
      handlerAnswer(),
    );
    expect(read).not.toHaveBeenCalled();
  });
});

describe('pageLanguageOf', () => {
  it('reads the language from <html lang>', () => {
    expect(pageLanguageOf(handlerPage)).toBe('ro');
  });
});
