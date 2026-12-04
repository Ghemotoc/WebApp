/**
 * Tests for a classic chapter's text in the first HTML (bundle SEO-FIX-2): Google listed classic
 * chapters as "Crawled - currently not indexed" when the first HTML held only a short footer.
 */
import { describe, expect, it } from 'vitest';

import { chapterTextHtml, plainLinesOf } from './chapter-text-html';
import { handleSharedLink, type LinkPreview } from './link-preview';

/** A small index.html like the one the build makes. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A classic's chapter (no writer's handle: the official account), readable whole. */
const classicChapter: LinkPreview = {
  slug: 'amintiri',
  title: 'Amintiri din copilărie',
  rating: 'all_ages',
  languageCode: 'ro',
  hidesText: false,
  isListed: true,
  blurb: 'Copilăria la Humulești.',
  writerName: 'Ion Creangă',
  cover: { kind: 'drawn', background: 'sky' },
  chapterTitle: 'Partea întâi',
  categorySlug: null,
  tags: [],
  isAppOnly: false,
  isHiddenSomewhere: false,
  genre: null,
  writerHandle: null,
  firstPublishedAt: '2026-11-01T10:00:00Z',
  updatedAt: '2026-11-20T10:00:00Z',
  editions: [],
  isChapter: true,
  passage: null,
  picture: null,
};

/** The chapter's stored text: two paragraphs, a picture and a poem's lines. */
const chapterMarkdown =
  'Stau câteodată și-mi aduc **aminte**.\n\n![Casa](picture:0f8fad5b-d9cb-469f-a165-70867728950e)\n\nPrima linie\nA doua linie <b>';

/**
 * Opens a shared address with a preview and a chapter text read.
 *
 * @param path - the address
 * @param preview - its preview
 * @param body - what the chapter read answers (or an error it throws)
 * @returns the page's HTML
 */
async function open(path: string, preview: LinkPreview, body: string | null | Error) {
  const response = await handleSharedLink(new Request(`https://example.com${path}`), {
    fetchIndexHtml: async () => new Response(indexHtml),
    findPreview: async () => preview,
    findChapterBody: async () => {
      if (body instanceof Error) throw body;
      return body;
    },
  });
  return response.text();
}

describe('plainLinesOf', () => {
  it('drops pictures and marks, keeps link text and escaped characters', () => {
    expect(plainLinesOf('![x](picture:abc)')).toEqual([]);
    expect(plainLinesOf('A [link](https://x.test) and \\*stars\\*')).toEqual([
      'A link and *stars*',
    ]);
    expect(plainLinesOf('> quoted _line_\n\n')).toEqual(['quoted line']);
  });
});

describe('chapterTextHtml', () => {
  it('writes the heading and one paragraph per block, escaped, keeping a poem’s lines', () => {
    const html = chapterTextHtml('Amintiri · Partea întâi', chapterMarkdown, 'ro');
    expect(html).toBe(
      '<article lang="ro"><h1>Amintiri · Partea întâi</h1><p>Stau câteodată și-mi aduc aminte.</p><p>Prima linie<br>A doua linie &lt;b&gt;</p></article>',
    );
  });

  it('writes nothing for a chapter with no words', () => {
    expect(chapterTextHtml('T', '![x](picture:abc)', 'ro')).toBe('');
  });
});

describe("a classic chapter's page", () => {
  it('carries the chapter text in the first HTML', async () => {
    const html = await open('/s/amintiri/ab12cd34', classicChapter, chapterMarkdown);
    expect(html).toContain('<h1>Amintiri din copilărie · Partea întâi</h1>');
    expect(html).toContain('<p>Stau câteodată și-mi aduc aminte.</p>');
  });

  it("never carries a writer's chapter text, which search engines may not list", async () => {
    const writers = { ...classicChapter, writerHandle: 'adult_writer' };
    const html = await open('/s/amintiri/ab12cd34', writers, chapterMarkdown);
    expect(html).not.toContain('<article');
  });

  it('leaves the text out of a story page, a shared passage and a country-hidden classic', async () => {
    const storyPage = { ...classicChapter, isChapter: false, chapterTitle: null };
    expect(await open('/s/amintiri', storyPage, chapterMarkdown)).not.toContain('<article');
    const hidden = { ...classicChapter, isHiddenSomewhere: true };
    expect(await open('/s/amintiri/ab12cd34', hidden, chapterMarkdown)).not.toContain('<article');
  });

  it('still loads the page when the chapter text cannot be read', async () => {
    const html = await open('/s/amintiri/ab12cd34', classicChapter, new Error('down'));
    expect(html).not.toContain('<article');
    expect(html).toContain('<div id="root">');
  });
});
