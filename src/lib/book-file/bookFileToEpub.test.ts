/**
 * Tests for the EPUB of a downloaded classic (story S1-E5-31): well-formed pages in the right
 * order and language, and nothing in the file that says when it was downloaded.
 */
import JSZip from 'jszip';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { exampleChapters, exampleFacts, exampleWords } from './bookFileExample';
import { bookFileToEpub } from './bookFileToEpub';
import { planBookFile, type BookFacts } from './planBookFile';

/** A tiny cover: the bytes don't matter to the maker. */
const cover = { data: new Uint8Array([1, 2, 3]), type: 'jpg' as const, width: 1000, height: 1500 };

/** The example book as EPUB bytes. */
function epubBytes(changes: Partial<BookFacts> = {}, chapters = exampleChapters) {
  return bookFileToEpub(
    planBookFile({ ...exampleFacts, ...changes }, chapters, exampleWords),
    cover,
  );
}

/** One file of the example book, as text. */
async function fileOf(name: string, changes: Partial<BookFacts> = {}): Promise<string> {
  const zip = await JSZip.loadAsync(await epubBytes(changes));
  return (await zip.file(`OEBPS/${name}`)?.async('string')) ?? '';
}

afterEach(() => {
  vi.useRealTimers();
});

describe('bookFileToEpub', () => {
  it('writes every page as well-formed XHTML', async () => {
    const zip = await JSZip.loadAsync(await epubBytes());
    const names = Object.keys(zip.files).filter((name) => /\.(xhtml|opf|ncx)$/.test(name));
    expect(names).toHaveLength(10);
    for (const name of names) {
      const text = (await zip.file(name)?.async('string')) ?? '';
      const parsed = new DOMParser().parseFromString(text, 'application/xml');
      expect(parsed.getElementsByTagName('parsererror'), name).toHaveLength(0);
    }
  });

  it('puts the pages in the order of the drawing', async () => {
    const opf = await fileOf('content.opf');
    const spine = [...opf.matchAll(/<itemref idref="([^"]+)"/g)].map((match) => match[1]);
    expect(spine).toEqual([
      'cover',
      'title',
      'publisher',
      'nav',
      'chapter-1',
      'chapter-2',
      'chapter-3',
      'last',
    ]);
    expect(opf).toContain('<dc:identifier id="book-id">https://example.com/s/the-lamp<');
  });

  it('is the same file on every day and for every reader', async () => {
    vi.useFakeTimers({ toFake: ['Date'], now: new Date('2027-01-05T10:00:00Z') });
    const first = await epubBytes();
    vi.setSystemTime(new Date('2027-03-09T21:30:00Z'));
    const second = await epubBytes();
    expect(first).toEqual(second);
    expect(await fileOf('content.opf')).toContain('2026-12-20T08:15:30Z');
  });

  it('lists the chapters in the contents with their numbers', async () => {
    const nav = await fileOf('nav.xhtml');
    const names = [...nav.matchAll(/<li><a href="[^"]+">([^<]+)<\/a><\/li>/g)].map(
      (match) => match[1],
    );
    expect(names).toEqual(['1. The bridge', 'Chapter 2', '3. At the door']);
  });

  it('keeps a poem’s indents, a play’s names and a footnote’s way back', async () => {
    expect(await fileOf('chapter-1.xhtml')).toContain('href="#note-ref-1"');
    expect(await fileOf('chapter-2.xhtml')).toContain('<p class="in-1">the river stays,</p>');
    const play = await fileOf('chapter-3.xhtml');
    expect(play).toContain('<span class="name">MARA</span> Who is there?');
    expect(play).toContain('<strong>Mara</strong> keeps the lamp');
  });

  it('turns an Arabic book from the right and keeps the publisher’s page from the left', async () => {
    expect(await fileOf('content.opf', { languageCode: 'ar' })).toContain(
      'page-progression-direction="rtl"',
    );
    expect(await fileOf('chapter-1.xhtml', { languageCode: 'ar' })).toContain('dir="rtl"');
    const publisher = await fileOf('publisher.xhtml', { languageCode: 'ar' });
    expect(publisher).toContain('lang="en"');
    expect(publisher).not.toContain('dir="rtl"');
  });

  it('leaves the contents out of the reading order of one chapter', async () => {
    const chapterUrl = 'https://example.com/s/the-lamp/abcd1234';
    const zip = await JSZip.loadAsync(await epubBytes({ chapterUrl }, exampleChapters.slice(0, 1)));
    const opf = (await zip.file('OEBPS/content.opf')?.async('string')) ?? '';
    expect(opf).not.toContain('<itemref idref="nav"/>');
    expect(opf).toContain('properties="nav"');
  });
});
