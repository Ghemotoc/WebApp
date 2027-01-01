/**
 * Tests for "More like this" in a story page's first HTML (SEO-PASS-1): crawlers reach each list a
 * story belongs to from the story itself, not only once the app has started.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleSharedLink, type LinkPreview } from './link-preview';
import { fetchStoryMoreLinks, moreLinksHtml, type MoreLink } from './story-more-links';

/** A small index.html like the one the build makes. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A writer's English poem whose page search engines may list. */
const poem: LinkPreview = {
  slug: 'rain',
  title: 'Rain',
  rating: 'all_ages',
  languageCode: 'en',
  hidesText: false,
  isListed: true,
  blurb: 'A sad poem.',
  writerName: 'Ink Wolf',
  cover: { kind: 'drawn', background: 'sky' },
  chapterTitle: null,
  categorySlug: 'poetry',
  tags: [],
  isAppOnly: false,
  isHiddenSomewhere: false,
  genre: null,
  writerHandle: 'inkwolf',
  firstPublishedAt: '2026-11-01T10:00:00Z',
  updatedAt: '2026-11-20T10:00:00Z',
  editions: [],
  isChapter: false,
  passage: null,
  picture: null,
};

const sadPoems: MoreLink = { path: '/discover/poetry/sad', name: 'Sad poems & verse' };

/**
 * Opens a story page with a links read.
 *
 * @param preview - the page's preview
 * @param links - what the read answers, or an error it throws
 * @returns the page's HTML and the language the read was asked in
 */
async function open(preview: LinkPreview, links: MoreLink[] | Error) {
  const languages: string[] = [];
  const response = await handleSharedLink(new Request('https://example.com/s/rain'), {
    fetchIndexHtml: async () => new Response(indexHtml),
    findPreview: async () => preview,
    findMoreLinks: async (_slug, language) => {
      languages.push(language);
      if (links instanceof Error) throw links;
      return links;
    },
  });
  return { html: await response.text(), languages };
}

describe('moreLinksHtml', () => {
  it('writes a heading and one escaped link per page', () => {
    expect(moreLinksHtml([sadPoems], 'en')).toBe(
      '<h2>More like this</h2><ul><li><a href="/discover/poetry/sad">Sad poems &amp; verse</a></li></ul>',
    );
  });

  it('writes nothing when there is no page', () => {
    expect(moreLinksHtml([], 'ro')).toBe('');
  });
});

describe('a story page’s first HTML', () => {
  it('links the lists the story belongs to, in the story’s language', async () => {
    const { html, languages } = await open(poem, [sadPoems]);
    expect(html).toContain('<a href="/discover/poetry/sad">');
    expect(languages).toEqual(['en']);
    const romanian = await open({ ...poem, languageCode: 'ron' }, []);
    expect(romanian.languages).toEqual(['ro']);
  });

  it('adds no links to a page search engines may not list, and still loads when the read fails', async () => {
    const hidden = await open({ ...poem, isListed: false }, [sadPoems]);
    expect(hidden.html).not.toContain('/discover/poetry/sad');
    const failed = await open(poem, new Error('down'));
    expect(failed.html).toContain('<div id="root">');
    expect(failed.html).not.toContain('More like this');
  });
});

describe('fetchStoryMoreLinks', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('names each listed page from saved_search_head and leaves thin ones out', async () => {
    const fetchMock = vi.fn(async (url: string, init: { body: string }) => {
      if (url.endsWith('/story_list_links')) {
        return Response.json([
          { category_slug: 'poetry', genre_slug: null, mood_slug: 'sad' },
          { category_slug: 'poetry', genre_slug: 'elegy', mood_slug: null },
        ]);
      }
      const key = (JSON.parse(init.body) as { list_key: string }).list_key;
      return Response.json({
        key,
        category_slug: 'poetry',
        mood_name_ro: key === 'poetry/sad' ? 'Trist' : null,
        genre_name_ro: key === 'poetry/elegy' ? 'Elegie' : null,
        is_listed: key === 'poetry/sad',
      });
    });
    vi.stubGlobal('fetch', fetchMock);
    const links = await fetchStoryMoreLinks(
      { supabaseUrl: 'https://db.test', anonKey: 'anon' },
      'rain',
      'ro',
    );
    expect(links).toHaveLength(1);
    expect(links[0]?.path).toBe('/ro/discover/poetry/sad');
    expect(links[0]?.name).toContain('Trist');
  });

  it('names plays once and leaves out the page that repeats a shorter one', async () => {
    const asked: string[] = [];
    vi.stubGlobal(
      'fetch',
      vi.fn(async (url: string, init: { body: string }) => {
        if (url.endsWith('/story_list_links')) {
          return Response.json([
            { category_slug: 'plays', genre_slug: null, mood_slug: 'sad' },
            { category_slug: 'plays', genre_slug: 'plays', mood_slug: null },
            { category_slug: 'plays', genre_slug: 'plays', mood_slug: 'sad' },
          ]);
        }
        const key = (JSON.parse(init.body) as { list_key: string }).list_key;
        asked.push(key);
        const isGenre = key === 'plays/plays';
        return Response.json({
          key,
          category_slug: 'plays',
          genre_slug: isGenre ? 'plays' : null,
          genre_name_en: isGenre ? 'Plays' : null,
          genre_name_ro: isGenre ? 'Teatru' : null,
          mood_name_en: isGenre ? null : 'Sad',
          mood_name_ro: isGenre ? null : 'Trist',
          is_listed: true,
        });
      }),
    );
    const settings = { supabaseUrl: 'https://db.test', anonKey: 'anon' };
    const links = await fetchStoryMoreLinks(settings, 'hamlet', 'en');
    expect(links.map((link) => link.name)).toEqual(['Sad plays and scripts', 'Plays and scripts']);
    expect(asked).not.toContain('plays/plays/sad');
  });
});
