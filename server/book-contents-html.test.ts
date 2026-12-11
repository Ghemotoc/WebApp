/**
 * Tests for a book page's title and contents in the first HTML (bundle SEO-FIX-3): Google listed
 * book pages as duplicates and found few chapters while the first HTML held only a short footer.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { bookContentsHtml, fetchBookContents, type BookChapter } from './book-contents-html';
import { handleSharedLink, type LinkPreview } from './link-preview';

/** A small index.html like the one the build makes. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A classic's book page (no writer's handle: the official account). */
const classicBook: LinkPreview = {
  slug: 'amintiri',
  title: 'Amintiri din copilărie',
  rating: 'all_ages',
  languageCode: 'ro',
  hidesText: false,
  isListed: true,
  blurb: 'Copilăria la Humulești.',
  writerName: 'Ion Creangă',
  cover: { kind: 'drawn', background: 'sky' },
  chapterTitle: null,
  categorySlug: null,
  tags: [],
  isAppOnly: false,
  isHiddenSomewhere: false,
  genre: null,
  writerHandle: null,
  firstPublishedAt: '2026-11-01T10:00:00Z',
  updatedAt: '2026-11-20T10:00:00Z',
  editions: [],
  isChapter: false,
  passage: null,
  picture: null,
};

/** Two chapters, the second without a title. */
const chapters: BookChapter[] = [
  { code: 'abcd1234', number: 1, title: 'Partea <întâi>' },
  { code: 'efgh5678', number: 2, title: null },
];

/**
 * Opens a shared address with a preview and a contents read.
 *
 * @param path - the address
 * @param preview - its preview
 * @param contents - what the contents read answers (or an error it throws)
 * @returns the page's HTML
 */
async function open(path: string, preview: LinkPreview, contents: BookChapter[] | Error) {
  const response = await handleSharedLink(new Request(`https://example.com${path}`), {
    fetchIndexHtml: async () => new Response(indexHtml),
    findPreview: async () => preview,
    findBookContents: async () => {
      if (contents instanceof Error) throw contents;
      return contents;
    },
  });
  return response.text();
}

describe('bookContentsHtml', () => {
  it('writes the title and a linked, escaped contents for a book whose chapters may be listed', () => {
    const book = { title: 'Amintiri', slug: 'amintiri', languageCode: 'ro' };
    expect(bookContentsHtml(book, chapters, true)).toBe(
      '<section lang="ro"><h1>Amintiri</h1><ol><li><a href="/s/amintiri/abcd1234">Partea &lt;întâi&gt;</a></li><li><a href="/s/amintiri/efgh5678">2</a></li></ol></section>',
    );
  });

  it('lists a writer’s chapters as plain text, never as links', () => {
    const book = { title: 'Mine', slug: 'mine', languageCode: 'en' };
    const html = bookContentsHtml(book, chapters, false);
    expect(html).not.toContain('<a ');
    expect(html).toContain('<li>Partea &lt;întâi&gt;</li>');
  });

  it('writes only the heading when there are no chapters, and leaves out an odd language', () => {
    const book = { title: 'Gol', slug: 'gol', languageCode: 'x"y' };
    expect(bookContentsHtml(book, [], true)).toBe('<section><h1>Gol</h1></section>');
  });
});

describe('fetchBookContents', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('keeps well-formed chapters and gives none for a book hidden in this country', async () => {
    const answers = [
      {
        chapters: [
          { code: 'abcd1234', number: 1, title: ' Unu ' },
          { code: 'bad', number: 2 },
        ],
      },
      { unavailable_here: true, chapters: [{ code: 'abcd1234', number: 1, title: 'Unu' }] },
    ];
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response(JSON.stringify(answers.shift()))),
    );
    const settings = { supabaseUrl: 'https://db.test', anonKey: 'anon' };
    expect(await fetchBookContents(settings, 'amintiri')).toEqual([
      { code: 'abcd1234', number: 1, title: 'Unu' },
    ]);
    expect(await fetchBookContents(settings, 'amintiri')).toEqual([]);
  });

  it('throws when the database answers with an error', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response('no', { status: 500 })),
    );
    await expect(
      fetchBookContents({ supabaseUrl: 'https://db.test', anonKey: 'a' }, 'x'),
    ).rejects.toThrow();
  });
});

describe('a book page’s first HTML', () => {
  it('holds a classic’s title and links to its chapters', async () => {
    const html = await open('/s/amintiri', classicBook, chapters);
    expect(html).toContain('<h1>Amintiri din copilărie</h1>');
    expect(html).toContain('<a href="/s/amintiri/abcd1234">');
  });

  it('lists a writer’s chapters without links', async () => {
    const html = await open('/s/amintiri', { ...classicBook, writerHandle: 'inkwolf' }, chapters);
    expect(html).toContain('<li>Partea &lt;întâi&gt;</li>');
    expect(html).not.toContain('href="/s/amintiri/abcd1234"');
  });

  it('gives no links for a classic hidden in some country', async () => {
    const html = await open('/s/amintiri', { ...classicBook, isHiddenSomewhere: true }, chapters);
    expect(html).not.toContain('href="/s/amintiri/abcd1234"');
  });

  it('adds no contents to a chapter page, and still loads when the read fails', async () => {
    const chapterPage = await open(
      '/s/amintiri/abcd1234',
      { ...classicBook, isChapter: true },
      chapters,
    );
    expect(chapterPage).not.toContain('<section');
    const failed = await open('/s/amintiri', classicBook, new Error('down'));
    expect(failed).toContain('<div id="root">');
    expect(failed).not.toContain('<section');
  });
});
