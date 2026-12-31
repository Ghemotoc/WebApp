/**
 * Tests for the language of a shared link's preview (story S1-E18-35; Robert, 24 Dec 2026: "The link
 * previews also need to be localised and translated"): the language in the link first, then the
 * shared story's own, then English, on every kind of page the share buttons link to.
 * Who runs it: `npm test`.
 */
import { describe, expect, it, vi } from 'vitest';

import { interfaceLanguages, type InterfaceLanguage } from '../src/schemas/interfaceLanguages';
import type { OpenLanguagesHost } from './app-page-language';
import { handleAppPage } from './app-page-head';
import { handleJoinPage, joinPageWords } from './join-head';
import { handleSharedLink, type LinkPreview } from './link-preview';
import { previewLanguageFor } from './preview-language';
import { handleProfilePage } from './profile-head';
import { handleSearchPage } from './search-page-head';
import { handleSeriesPage } from './series-head';
import { handleSpacePage } from './space-head';

/** The app's page, with a made-up product name. */
const fetchIndexHtml = async () =>
  new Response(
    '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>',
  );

/** A host where all ten languages are open. */
const everyLanguageOpen = { findOpenLanguages: async () => interfaceLanguages };

/** An English mystery. */
const story: LinkPreview = {
  slug: 'salt-mine',
  title: 'The Salt Mine',
  rating: 'all_ages',
  languageCode: 'en',
  hidesText: false,
  isListed: true,
  blurb: null,
  writerName: 'inkwolf',
  cover: null,
  chapterTitle: null,
  categorySlug: 'fiction',
  tags: [],
  isAppOnly: false,
  isHiddenSomewhere: false,
  genre: 'Mystery',
  writerHandle: 'ink',
  firstPublishedAt: null,
  updatedAt: null,
  editions: [],
  isChapter: false,
  passage: null,
  picture: null,
};

/** One meta tag's content. */
function meta(html: string, name: string): string {
  return new RegExp(`(?:property|name)="${name}" content="([^"]*)"`).exec(html)?.[1] ?? '';
}

/** Opens a shared story and returns its HTML. */
async function openStory(query: string, preview: LinkPreview = story, host = everyLanguageOpen) {
  const response = await handleSharedLink(
    new Request(`https://example.com/s/${preview.slug}${query}`),
    {
      ...host,
      fetchIndexHtml,
      // Like fetchLinkPreview(): the row's language is known only once the story is read.
      findPreview: async (_address, chooseLanguage) => ({
        ...preview,
        wordsLanguage: await chooseLanguage(preview.languageCode),
      }),
    },
  );
  return response.text();
}

describe('pages with one address for every language (S1-E18-40)', () => {
  const open = async (path: string, host: OpenLanguagesHost = everyLanguageOpen) => {
    const request = new Request(`https://example.com${path}`);
    const pages = { ...host, fetchIndexHtml };
    const answer = path.startsWith('/search')
      ? handleSearchPage(request, pages)
      : handleAppPage(request, pages);
    return (await answer).text();
  };

  it('classics, the list of spaces and search follow the language of the link', async () => {
    for (const path of ['/classics', '/spaces', '/search']) {
      const english = meta(await open(path), 'og:title');
      const titles = new Set([english]);
      for (const language of interfaceLanguages.filter((code) => code !== 'en')) {
        const html = await open(`${path}?lang=${language}`);
        titles.add(meta(html, 'og:title'));
        expect(html).toContain(`<html lang="${language}">`);
        expect(meta(html, 'og:url')).toBe(`https://example.com${path}?lang=${language}`);
        // Search engines still list one address.
        expect(html).toContain(`<link rel="canonical" href="https://example.com${path}">`);
      }
      // Two languages may share a word; most must differ from English.
      expect(titles.size, path).toBeGreaterThan(5);
    }
  });

  it('stays in English for a closed language', async () => {
    const closed = { findOpenLanguages: async () => ['en', 'ro'] as const };
    expect(await open('/classics?lang=sv', closed)).toContain('<html lang="en">');
  });
});

describe('previewLanguageFor', () => {
  const url = (query: string) => new URL(`https://example.com/s/a${query}`);

  it('takes the link’s language, then the story’s own, then English', async () => {
    const pick = (query: string, own: string | null) =>
      previewLanguageFor(url(query), everyLanguageOpen, own);
    expect(await pick('?lang=sv', 'fr')).toBe('sv');
    expect(await pick('', 'fr')).toBe('fr');
    expect(await pick('', 'ru')).toBe('en');
    expect(await pick('', 'ron')).toBe('ro');
    expect(await pick('', 'pt-BR')).toBe('pt');
    expect(await pick('', 'no')).toBe('nb');
    expect(await pick('', null)).toBe('en');
    expect(await pick('?lang=xx', 'ro')).toBe('ro');
    expect(await pick('?lang=<script>', null)).toBe('en');
  });

  it('passes over a language staff have closed', async () => {
    const swedishClosed = {
      findOpenLanguages: async (): Promise<InterfaceLanguage[]> => ['en', 'ro', 'fr'],
    };
    expect(await previewLanguageFor(url('?lang=sv'), swedishClosed, 'fr')).toBe('fr');
    expect(await previewLanguageFor(url('?lang=sv'), swedishClosed, null)).toBe('en');
  });

  it('is English when the open languages can’t be read', async () => {
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const broken = { findOpenLanguages: () => Promise.reject(new Error('down')) };
    expect(await previewLanguageFor(url('?lang=sv'), broken, null)).toBe('en');
    expect(await previewLanguageFor(url('?lang=ro'), broken, null)).toBe('ro');
    warn.mockRestore();
  });
});

describe('a shared story’s preview', () => {
  it('is in Swedish for a Swedish link, with the writer’s title as it is and a plain canonical', async () => {
    const html = await openStory('?lang=sv');
    expect(meta(html, 'og:title')).toBe('The Salt Mine');
    // The form in Swedish, never the English genre inside a Swedish sentence.
    expect(meta(html, 'og:description')).toBe('Skönlitteratur av inkwolf. Läs gratis på Brand.');
    expect(html).toContain('<title>The Salt Mine av inkwolf · Brand</title>');
    expect(html).toContain('<link rel="canonical" href="https://example.com/s/salt-mine">');
    // Facebook reads the preview from og:url, so it names the language too.
    expect(meta(html, 'og:url')).toBe('https://example.com/s/salt-mine?lang=sv');
    expect(html).toContain('<footer lang="sv">');
    expect(html).toContain('<cite lang="en">The Salt Mine</cite>');
  });

  it('keeps the shared address plain when the link names no open language', async () => {
    expect(meta(await openStory(''), 'og:url')).toBe('https://example.com/s/salt-mine');
    expect(meta(await openStory('?lang=xx'), 'og:url')).toBe('https://example.com/s/salt-mine');
    expect(meta(await openStory('?utm_source=x'), 'og:url')).toBe(
      'https://example.com/s/salt-mine',
    );
  });

  it('follows the story’s own language when the link names none', async () => {
    const french = { ...story, languageCode: 'fr', genre: 'Policier' };
    expect(meta(await openStory('', french), 'og:description')).toMatch(
      /^Policier (de|par) inkwolf/,
    );
    // That name fits French only, so English words say the form.
    expect(meta(await openStory('?lang=en', french), 'og:description')).toMatch(/^Fiction by/);
    expect(meta(await openStory(''), 'og:description')).toBe(
      'Mystery by inkwolf. Read free on Brand.',
    );
  });

  it('names the genre in the link’s language once the database gives it (S1-E18-36)', async () => {
    const named = {
      ...story,
      genreNames: { en: 'Mystery', sv: 'Mysterier', de: 'Krimi', fr: null },
    };
    expect(meta(await openStory('?lang=sv', named), 'og:description')).toMatch(/^Mysterier av/);
    // The footer's sentence keeps a German noun's capital.
    expect(await openStory('?lang=de', named)).toContain('Krimi');
    expect(await openStory('?lang=de', named)).not.toContain('krimi');
    // A genre without a name in the language leaves the form.
    expect(meta(await openStory('?lang=fr', named), 'og:description')).toMatch(/^Fiction (de|par)/);
  });

  it('has words of its own in all ten languages', async () => {
    const lines = await Promise.all(
      interfaceLanguages.map(async (language) =>
        meta(await openStory(`?lang=${language}`), 'og:description'),
      ),
    );
    // Danish and Norwegian may say the same; English shows up once only.
    expect(lines.filter((line) => line.includes('Read free on'))).toHaveLength(1);
    for (const line of lines) expect(line).not.toContain('{{');
  });

  it('translates what stands for a classic’s unknown author, Romanian included', async () => {
    const hymn = { ...story, writerHandle: null, writerName: 'Hindu scripture', title: 'Hymn' };
    expect(meta(await openStory('?lang=sv', hymn), 'og:description')).toContain(
      'Hinduisk helig skrift',
    );
    expect(meta(await openStory('?lang=ro', hymn), 'og:description')).not.toContain('scripture');
    // A member may be called Anonymous.
    const member = { ...story, writerName: 'Anonymous' };
    expect(meta(await openStory('?lang=sv', member), 'og:description')).toContain('Anonymous');
  });
});

describe('the other pages people share', () => {
  const ask = (path: string) => new Request(`https://example.com${path}`);

  it('words a profile’s title in the link’s language, English without one', async () => {
    const host = {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findHead: async () => ({ displayName: 'lia', bio: '', indexable: true }),
    };
    const swedish = await (await handleProfilePage(ask('/u/lia?lang=sv'), host)).text();
    expect(meta(swedish, 'og:title')).toContain('Berättelser, dikter och läslistor');
    const plain = await (await handleProfilePage(ask('/u/lia'), host)).text();
    expect(meta(plain, 'og:title')).toContain('Stories, poems and reading lists');
  });

  it('words a series and a space’s thread in the link’s language', async () => {
    const series = await handleSeriesPage(ask('/series/salt?lang=de'), {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findHead: async () => ({ seriesName: 'Salt', writerName: 'lia', bookTitles: ['One'] }),
    });
    expect(await series.text()).toContain('<html lang="de">');
    const thread = await handleSpacePage(ask('/forums/space-cercul/3?lang=sv'), {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findHead: async () => ({
        indexable: true,
        card: null,
        description: null,
        thread: { title: 'Winter towns', spaceName: 'Cercul', language: 'en' as const },
      }),
    });
    const line = meta(await thread.text(), 'og:description');
    expect(line).toMatch(/^Winter towns\. /);
    expect(line).not.toContain('Join the talk');
  });

  it('words joining and an invite in the link’s language, before the inviter’s', async () => {
    const host = {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findCard: async () => null,
      findInviteLanguage: async () => 'ro' as const,
    };
    const invite = await (await handleJoinPage(ask('/join/ABC?lang=sv'), host)).text();
    expect(meta(invite, 'og:description')).toBe(joinPageWords('invite', 'sv', 'Brand').description);
    const plain = await (await handleJoinPage(ask('/join/ABC'), host)).text();
    expect(meta(plain, 'og:description')).toBe(joinPageWords('invite', 'ro', 'Brand').description);
    const signUp = await (await handleJoinPage(ask('/sign-up?lang=sv'), host)).text();
    expect(meta(signUp, 'og:locale')).toBe('sv_SE');
    expect(signUp).toContain('<h1>Säg hej.');
  });

  it('keeps the link’s language in the shared address of a profile, a series and the join page', async () => {
    const profile = await handleProfilePage(ask('/u/ink?lang=sv'), {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findHead: async () => ({ displayName: 'Ink', bio: '', indexable: true }),
    });
    expect(meta(await profile.text(), 'og:url')).toBe('https://example.com/u/ink?lang=sv');
    const series = await handleSeriesPage(ask('/series/salt?lang=sv'), {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findHead: async () => ({ seriesName: 'Salt', writerName: 'Ink', bookTitles: ['One'] }),
    });
    const seriesHtml = await series.text();
    expect(meta(seriesHtml, 'og:url')).toBe('https://example.com/series/salt?lang=sv');
    expect(seriesHtml).toContain('<link rel="canonical" href="https://example.com/series/salt">');
    const joinHost = {
      ...everyLanguageOpen,
      fetchIndexHtml,
      findCard: async () => null,
      findInviteLanguage: async () => null,
    };
    const signUp = await (await handleJoinPage(ask('/sign-up?lang=sv'), joinHost)).text();
    expect(meta(signUp, 'og:url')).toBe('https://example.com/sign-up?lang=sv');
    expect(signUp).toContain('<link rel="canonical" href="https://example.com/sign-up">');
  });
});
