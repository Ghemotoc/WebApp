/**
 * Tests for the website pages' search and share tags (story S1-E11-37; bundle SEO-1b), at the
 * addresses with a country and language and at the older ones (bundle LOCALISE-1).
 */
import { describe, expect, it, vi } from 'vitest';

import {
  documentTitleOf,
  fetchWebsiteHead,
  handleWebsitePage,
  homeExtraTags,
  homeQuestionsOf,
  linkCardRequestOf,
  parseWebsiteAddress,
  pictureTagsOf,
  plainWordsOf,
  visibleWordsHtml,
  visibleWordsOf,
  withClassicsCount,
  websiteHeadFrom,
  withoutTokens,
  type WebsiteAddress,
  type WebsiteHead,
  type WebsiteHeadHost,
} from './website-head';
import type { WebsiteMarket, WebsitePlace } from '../src/lib/websitePlace';
import { brandSocialProfiles } from '../src/config/socialProfiles';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** What the fake host was asked, so a test can check the place it passed on. */
interface Asked {
  address: WebsiteAddress | null;
  place: WebsitePlace | null;
}

/** Two markets: Romania is open, Sweden isn't yet. */
const markets: WebsiteMarket[] = [
  { countryCode: 'RO', languages: ['ro', 'en'], listedLanguages: ['ro', 'en'] },
  { countryCode: 'SE', languages: ['sv', 'en'], listedLanguages: [] },
];

/** A host that serves indexHtml and answers with the given head (or throws). */
function fakeHost(head: WebsiteHead | null | Error, asked?: Asked): WebsiteHeadHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml, { headers: { ETag: '"abc"' } }),
    findHead: async (address, place) => {
      if (asked !== undefined) {
        asked.address = address;
        asked.place = place;
      }
      if (head instanceof Error) throw head;
      return head;
    },
    findMarkets: async () => markets,
    cloudflareCountry: 'se',
  };
}

/** A head as staff would leave it: a title, a description, Romanian, listed. */
const romanianHome: WebsiteHead = {
  title: 'Scrie aici, capitol cu capitol',
  tabTitle: 'Scrie aici, capitol cu capitol',
  description: 'Publică povești și poezii.',
  language: 'ro',
  isHidden: false,
  homeExtras: { googleCode: '', bingCode: '' },
};

describe('parseWebsiteAddress', () => {
  it('reads the home page and a help page, with or without a final slash', () => {
    expect(parseWebsiteAddress('/')).toEqual({ kind: 'home_page', place: null });
    expect(parseWebsiteAddress('/help/raportare')).toEqual({
      kind: 'help_page',
      entryKey: 'raportare',
      place: null,
    });
    expect(parseWebsiteAddress('/help/raportare/')).toEqual({
      kind: 'help_page',
      entryKey: 'raportare',
      place: null,
    });
  });

  it('reads the language an address starts with (LANG-1)', () => {
    const place = { country: '', language: 'sv' };
    expect(parseWebsiteAddress('/sv')).toEqual({ kind: 'home_page', place });
    expect(parseWebsiteAddress('/sv/')).toEqual({ kind: 'home_page', place });
    expect(parseWebsiteAddress('/sv/help/rapportera')).toEqual({
      kind: 'help_page',
      entryKey: 'rapportera',
      place,
    });
    expect(parseWebsiteAddress('/sv/help')).toEqual({ kind: 'help_home', place });
    expect(parseWebsiteAddress('/sv/discover')).toBeNull();
  });

  it('reads the help centre on its own, and leaves other pages and odd addresses alone', () => {
    expect(parseWebsiteAddress('/help')).toEqual({ kind: 'help_home', place: null });
    expect(parseWebsiteAddress('/discover')).toBeNull();
    expect(parseWebsiteAddress('/help/Big<Name>')).toBeNull();
    expect(parseWebsiteAddress('/help/one/two')).toBeNull();
  });
});

describe('websiteHeadFrom', () => {
  it('uses the search fields staff filled in', () => {
    const head = websiteHeadFrom(
      { kind: 'home_page', place: null },
      {
        entry_key: 'home',
        language_code: 'en',
        content: {
          headlineFirst: 'Write here',
          lede: 'The lede.',
          search: { title: 'Stories, poems and essays', description: 'Share your writing.' },
        },
      },
    );
    expect(head).toEqual({
      title: 'Stories, poems and essays',
      tabTitle: 'Stories, poems and essays',
      description: 'Share your writing.',
      language: 'en',
      isHidden: false,
      homeExtras: { googleCode: '', bingCode: '' },
      visible: { heading: 'Write here', paragraphs: ['The lede.'] },
    });
  });

  it('falls back to the home page’s headline and introduction when the fields are empty', () => {
    const head = websiteHeadFrom(
      { kind: 'home_page', place: null },
      {
        entry_key: 'home',
        language_code: 'ro',
        content: {
          headlineFirst: 'Scrie aici,',
          headlineSecond: 'capitol cu capitol',
          lede: 'Publică povești.',
          search: { title: ' ', description: '', hidden: true },
        },
      },
    );
    expect(head.title).toBe('Scrie aici, capitol cu capitol');
    // With no search title, the tab shows the headline (SEO-FIX-4: never the site's name alone).
    expect(head.tabTitle).toBe('Scrie aici, capitol cu capitol');
    expect(head.description).toBe('Publică povești.');
    expect(head.isHidden).toBe(true);
  });

  it('falls back to a help page’s title and the plain words of its body, cut at a word', () => {
    const body = `## Cum raportezi\n\nApasă **Raportează** sau [scrie-ne](/contact). ${'cuvânt '.repeat(40)}`;
    const head = websiteHeadFrom(
      { kind: 'help_page', entryKey: 'raportare', place: null },
      { entry_key: 'raportare', language_code: 'ro', content: { title: 'Raportare', body } },
    );
    expect(head.title).toBe('Raportare');
    expect(head.tabTitle).toBe('Raportare');
    expect(head.description.startsWith('Cum raportezi. Apasă Raportează sau scrie-ne.')).toBe(true);
    expect(head.description.length).toBeLessThanOrEqual(161);
    expect(head.description.endsWith('…')).toBe(true);
  });
});

describe('visibleWordsOf', () => {
  it('gives the home page’s headline and the words of its blocks, never the search fields', () => {
    const words = visibleWordsOf('home_page', {
      headlineFirst: 'Write stories.',
      headlineSecond: 'Get read.',
      lede: 'Post stories one chapter at a time.',
      heroNote: 'Free to read and write.',
      points: ['A retired point the page no longer shows'],
      storyParts: { heading: 'Everything a story needs', lede: '' },
      steps: {
        heading: 'Start in 3 steps',
        items: [{ title: 'Join free', body: 'An email and a pen name.' }, 'not a step'],
      },
      stay: { heading: 'Why readers and writers stay', cards: [{ title: 'Kind notes', body: '' }] },
      search: { title: 'Search title', description: 'Search description' },
    });
    expect(words).toEqual({
      heading: 'Write stories. Get read.',
      paragraphs: [
        'Post stories one chapter at a time.',
        'Free to read and write.',
        'Everything a story needs',
        'Start in 3 steps',
        'Join free. An email and a pen name.',
        'Why readers and writers stay',
        'Kind notes',
      ],
    });
  });

  it('gives a help page’s title and the plain words of its body', () => {
    const words = visibleWordsOf('help_page', {
      title: 'Raportare',
      body: '## Cum\n\nApasă **Raportează**.',
    });
    expect(words).toEqual({ heading: 'Raportare', paragraphs: ['Cum. Apasă Raportează.'] });
  });

  it('gives nothing when the page has no heading, so no empty <main> is written', () => {
    expect(visibleWordsOf('home_page', { lede: 'Only a lede.' })).toBeUndefined();
    expect(visibleWordsHtml(undefined, 'Brand')).toBe('');
  });

  it('escapes every word and names the product where the CMS text says {{productName}}', () => {
    const html = visibleWordsHtml(
      { heading: '<b>Hi</b>', paragraphs: ['{{productName}} only shows it & you keep it.'] },
      'Brand',
    );
    expect(html).toBe(
      '<main><h1>&lt;b&gt;Hi&lt;/b&gt;</h1><p>Brand only shows it &amp; you keep it.</p></main>',
    );
  });
});

describe('the home page’s first HTML (SEO-FIX-4)', () => {
  it('carries the facts line and each tab of “Everything a story needs”', () => {
    const words = visibleWordsOf('home_page', {
      headlineFirst: 'Read more.',
      headlineSecond: 'Write more.',
      factsLine: 'Free to join',
      storyParts: {
        heading: 'Everything a story needs',
        lede: '',
        write: { heading: 'Write in a calm editor', body: 'Chapters save as you type.' },
        read: { heading: 'Read anywhere', body: '' },
        together: 'not a tab',
        classes: { heading: '', body: 'A private space for each class.' },
      },
    });
    expect(words?.paragraphs).toEqual([
      'Free to join',
      'Everything a story needs',
      'Write in a calm editor. Chapters save as you type.',
      'Read anywhere',
      'A private space for each class.',
    ]);
  });

  it('carries what the pictures say and the last band (S1-E11-85)', () => {
    const words = visibleWordsOf('home_page', {
      headlineFirst: 'Read more.',
      storyParts: {
        together: {
          heading: 'Share your thoughts',
          body: 'Tell writers what you liked.',
          line: 'The last letter was addressed to her.',
          lineRest: 'She had read the others.',
        },
        classes: {
          heading: 'A private space',
          body: 'For schools.',
          figure: '10',
          figureLabel: 'class points a week',
          points: ['Tasks', 'Competitions', 'Certificates'],
        },
      },
      closing: { heading: 'Every story starts tangled.', body: 'The guides are free.' },
    });
    expect(words?.paragraphs).toEqual([
      'Share your thoughts. Tell writers what you liked. The last letter was addressed to her. She had read the others.',
      'A private space. For schools. 10 class points a week. Tasks, Competitions, Certificates',
      'Every story starts tangled.',
      'The guides are free.',
    ]);
  });

  it('writes the live number of classics into the words and the answers', () => {
    const words = {
      heading: 'Read more.',
      paragraphs: ['{{classicsCount}} classics, free.'],
      questions: {
        heading: 'Before you join',
        items: [{ question: 'What is it?', answer: 'A site with {{classicsCount}} classics.' }],
      },
    };
    const filled = withClassicsCount(words, 4475, 'en');
    expect(filled.paragraphs).toEqual(['4,475 classics, free.']);
    expect(filled.questions?.items[0]?.answer).toBe('A site with 4,475 classics.');
    // The number can't be read: words stand in, never a raw token.
    expect(withClassicsCount(words, null, 'en').paragraphs).toEqual([
      'Thousands of classics, free.',
    ]);
  });

  it('lists the home page’s questions with their answers, in order, leaving out Help-only ones', () => {
    const questions = homeQuestionsOf('Before you join', [
      {
        content: {
          question: 'Are there ads?',
          answer: 'Not **now**.',
          position: 2,
          showOn: 'both',
        },
      },
      { content: { question: 'Is it free?', answer: 'Yes.', position: 1, showOn: 'home' } },
      {
        content: {
          question: 'How do I report?',
          answer: 'Press Report.',
          position: 0,
          showOn: 'help',
        },
      },
      { content: { question: 'Empty answer', answer: '', position: 3, showOn: 'home' } },
    ]);
    expect(questions).toEqual({
      heading: 'Before you join',
      items: [
        { question: 'Is it free?', answer: 'Yes.' },
        { question: 'Are there ads?', answer: 'Not now.' },
      ],
    });
    expect(homeQuestionsOf('', [{ content: { question: 'Q', answer: 'A' } }])).toBeUndefined();
  });

  it('writes the questions as headings with their answers after the page’s words', () => {
    const html = visibleWordsHtml(
      {
        heading: 'Read more.',
        paragraphs: [],
        questions: {
          heading: 'Before you join',
          items: [{ question: 'Free?', answer: 'Yes & no.' }],
        },
      },
      'Brand',
    );
    expect(html).toBe(
      '<main><h1>Read more.</h1><h2>Before you join</h2><h3>Free?</h3><p>Yes &amp; no.</p></main>',
    );
  });

  it('never shows a raw token only the live page fills in', () => {
    expect(withoutTokens('{{classicsCount}} classics on {{productName}}.', 'Brand')).toBe(
      'classics on Brand.',
    );
  });
});

describe('plainWordsOf', () => {
  it('drops Markdown marks and keeps link text', () => {
    expect(plainWordsOf('# Title\n\n- one *two*\n> quote [link](/x) `code`')).toBe(
      'Title. one two quote link code',
    );
  });
});

describe('documentTitleOf', () => {
  it('puts the site’s name after the page’s title, or uses it alone', () => {
    expect(documentTitleOf(romanianHome, 'Brand')).toBe('Scrie aici, capitol cu capitol · Brand');
    expect(documentTitleOf({ ...romanianHome, tabTitle: '' }, 'Brand')).toBe('Brand');
  });

  it('adds the words for the kind of page while the title stays within 60 characters', () => {
    const helpPage = { ...romanianHome, tabTitle: 'Primii pași' };
    expect(documentTitleOf(helpPage, 'SiteName', ['Ajutor pentru scriitori și cititori'])).toBe(
      'Primii pași · Ajutor pentru scriitori și cititori · SiteName',
    );
  });
});

describe('homeExtraTags', () => {
  const page = { siteName: 'Brand', origin: 'https://example.test' };

  it('adds the verification codes staff entered as meta tags', () => {
    const tags = homeExtraTags({ googleCode: 'abc_DEF-123', bingCode: '0A1B2C' }, page);
    expect(tags).toContain('<meta name="google-site-verification" content="abc_DEF-123">');
    expect(tags).toContain('<meta name="msvalidate.01" content="0A1B2C">');
  });

  it('leaves out an empty code and anything that isn’t a code, so a pasted tag can’t break the page', () => {
    const tags = homeExtraTags(
      { googleCode: '"><script>alert(1)</script>', bingCode: '' },
      page,
    ).join('');
    expect(tags).not.toContain('google-site-verification');
    expect(tags).not.toContain('msvalidate');
    expect(tags).not.toContain('<script>alert');
  });

  it('names every official social profile as sameAs on the organisation (SEO-SAMEAS-1)', () => {
    const tags = homeExtraTags({ googleCode: '', bingCode: '' }, page);
    const script = tags.find((tag) => tag.startsWith('<script type="application/ld+json">')) ?? '';
    const json = script.replace('<script type="application/ld+json">', '').replace('</script>', '');
    const data = JSON.parse(json) as { '@graph': { '@type': string; sameAs?: string[] }[] };
    const organisation = data['@graph'].find((node) => node['@type'] === 'Organization');
    expect(organisation?.sameAs).toEqual(brandSocialProfiles.map((profile) => profile.url));
    expect(organisation?.sameAs?.length).toBeGreaterThan(0);
  });

  it('keeps a site name with HTML in it inside the data block', () => {
    const tags = homeExtraTags(
      { googleCode: '', bingCode: '' },
      { ...page, siteName: '</script><b>' },
    );
    expect(tags.join('')).not.toContain('</script><b>');
  });
});

describe('link cards (NEWLOOK-13b, board P05)', () => {
  it('asks for a help page’s and a guide’s own card, and the site card for every other page', () => {
    const place = null;
    expect(linkCardRequestOf({ kind: 'help_page', entryKey: 'reporting', place })).toEqual({
      kind: 'help_page',
      key: 'reporting',
    });
    expect(
      linkCardRequestOf({ kind: 'guide', areaKey: 'start', entryKey: 'first-chapter', place }),
    ).toEqual({ kind: 'guide', key: 'first-chapter' });
    for (const address of [
      { kind: 'home_page', place },
      { kind: 'help_home', place },
      { kind: 'guides_home', place },
      { kind: 'guide_area', entryKey: 'start', place },
    ] as WebsiteAddress[]) {
      expect(linkCardRequestOf(address)).toEqual({ kind: 'home_page', key: null });
    }
  });

  it('shows the drawn card with its size and alt text when there is one', () => {
    const card = { url: 'https://db.example.test/card.png', alt: 'Example: read and write.' };
    const tags = pictureTagsOf(
      { ...romanianHome, card },
      { siteName: 'Brand', origin: 'https://example.test' },
    );
    expect(tags).toContain('<meta property="og:image" content="https://db.example.test/card.png">');
    expect(tags).toContain('<meta property="og:image:alt" content="Example: read and write.">');
    expect(tags).toContain('<meta name="twitter:card" content="summary_large_image">');
    expect(tags.join('')).not.toContain('/link-previews/');
  });

  it('shows the picture of Help for the help page about plans, and asks for no card', async () => {
    const asked: string[] = [];
    vi.stubGlobal('fetch', async (address: string | URL) => {
      asked.push(String(address));
      const content = { title: 'Plans and free Pro', body: 'How plans work.' };
      return Response.json([{ entry_key: 'plans-and-free-pro', language_code: 'en', content }]);
    });
    const settings = { supabaseUrl: 'https://db.example.test', anonKey: 'anon' };
    const address = { kind: 'help_page', entryKey: 'plans-and-free-pro', place: null } as const;
    const head = await fetchWebsiteHead(settings, address, { country: 'ro', language: 'en' });
    vi.unstubAllGlobals();
    expect(asked.filter((one) => one.includes('website_link_card'))).toEqual([]);
    expect(head?.title).toBe('Plans and free Pro');
    expect(
      head === null
        ? ''
        : pictureTagsOf(head, { siteName: 'Brand', origin: 'https://example.test' })[0],
    ).toContain('/link-previews/pages/help-en-');
  });

  it('shows the general picture in the page’s language while no card is drawn', () => {
    const tags = pictureTagsOf(
      { ...romanianHome, card: null },
      { siteName: 'Brand', origin: 'https://example.test' },
    );
    expect(tags[0]).toMatch(
      /content="https:\/\/example\.test\/link-previews\/pages\/general-ro-[0-9a-f]{10}\.png"/u,
    );
  });

  it('writes the drawn card into the page the handler sends', async () => {
    const card = { url: 'https://db.example.test/site-ro.png', alt: 'Example: scrie aici.' };
    const response = await handleWebsitePage(
      new Request('https://example.test/ro'),
      fakeHost({ ...romanianHome, card }),
    );
    const html = await response.text();
    expect(html).toContain('og:image" content="https://db.example.test/site-ro.png"');
    expect(html).not.toContain('/link-previews/');
  });
});

describe('handleWebsitePage', () => {
  it('writes the title, description, canonical link, share tags and language into the home page', async () => {
    const asked: Asked = { address: null, place: null };
    const response = await handleWebsitePage(
      new Request('https://example.test/?utm_source=x'),
      fakeHost({ ...romanianHome, language: 'en' }, asked),
    );
    const html = await response.text();
    // A plain address is English (LANG-1); the visitor's country only picks a country's own
    // wording where there is one.
    expect(asked).toEqual({
      address: { kind: 'home_page', place: null },
      place: { country: 'se', language: 'en' },
    });
    // The title is marked, so the app puts the site's name back on the next screen.
    expect(html).toContain(
      '<title data-page-head data-site-name="Brand">Scrie aici, capitol cu capitol · Brand</title>',
    );
    expect(html).toContain('<html lang="en">');
    expect(html).toContain('<meta name="description" content="Publică povești și poezii.">');
    // The canonical address names only the language, so search engines list one address per
    // page; it carries no query, so tracking codes never spread (S1-E4-05).
    expect(html).toContain('<link rel="canonical" href="https://example.test/">');
    // The page's other languages: each listed language once (Swedish isn't listed yet).
    expect(html).toContain('<link rel="alternate" hreflang="ro" href="https://example.test/ro">');
    expect(html).toContain('<link rel="alternate" hreflang="en" href="https://example.test/">');
    expect(html).not.toContain('hreflang="sv"');
    // Everyone else reads English at the plain address.
    expect(html).toContain(
      '<link rel="alternate" hreflang="x-default" href="https://example.test/">',
    );
    expect(html).toContain('<meta property="og:site_name" content="Brand">');
    // The general picture in the page's language, shown large (S1-E18-65).
    expect(html).toContain('og:image" content="https://example.test/link-previews/pages/general-');
    expect(html).toContain('<meta name="twitter:card" content="summary_large_image">');
    // The organisation and website data, named from index.html (S1-E11-38), linked as one
    // entity with the home page's description and the interface's languages (GEO-1).
    const json = /<script type="application\/ld\+json">(.*)<\/script>/.exec(html)?.[1] ?? '{}';
    expect(JSON.parse(json)).toEqual({
      '@context': 'https://schema.org',
      '@graph': [
        {
          '@type': 'Organization',
          '@id': 'https://example.test/#organization',
          name: 'Brand',
          url: 'https://example.test/',
          logo: 'https://example.test/brand/apple-touch-icon.png',
          sameAs: brandSocialProfiles.map((profile) => profile.url),
          description: 'Publică povești și poezii.',
        },
        {
          '@type': 'WebSite',
          '@id': 'https://example.test/#website',
          name: 'Brand',
          url: 'https://example.test/',
          inLanguage: ['en', 'ro'],
          publisher: { '@id': 'https://example.test/#organization' },
          description: 'Publică povești și poezii.',
        },
      ],
    });
    expect(html).not.toContain('noindex');
    expect(response.headers.get('ETag')).toBeNull();
  });

  it('writes the page’s own words into the first HTML, for crawlers that never run JavaScript', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/ro'),
      fakeHost({
        ...romanianHome,
        visible: { heading: 'Scrie povești.', paragraphs: ['Publică.'] },
      }),
    );
    const html = await response.text();
    expect(html).toContain(
      '<div id="root"><main><h1>Scrie povești.</h1><p>Publică.</p></main></div>',
    );
  });

  it('escapes what staff wrote, so a title like <script> stays text', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/help/ajutor'),
      fakeHost({
        ...romanianHome,
        title: '<script>alert(1)</script>',
        tabTitle: '<script>alert(1)</script>',
      }),
    );
    const html = await response.text();
    expect(html).not.toContain('<script>alert(1)</script>');
    expect(html).toContain('&lt;script&gt;');
  });

  it('asks search engines not to list a page staff hid', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/help/ajutor/'),
      fakeHost({ ...romanianHome, language: 'en', isHidden: true }),
    );
    const html = await response.text();
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(html).toContain('<meta name="robots" content="noindex">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/help/ajutor">');
  });

  it('names the English page as the original while a translation isn’t finished (S1-E18-02)', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/ro/help/ajutor'),
      fakeHost({ ...romanianHome, language: 'en' }),
    );
    const html = await response.text();
    expect(html).toContain('<html lang="en">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/help/ajutor">');
    expect(html).not.toContain('hreflang');
  });

  it('reads a page in the language in its address', async () => {
    const asked: Asked = { address: null, place: null };
    const response = await handleWebsitePage(
      new Request('https://example.test/ro/help/raportare?utm_source=x'),
      fakeHost({ ...romanianHome, homeExtras: null }, asked),
    );
    const html = await response.text();
    expect(asked.place).toEqual({ country: 'se', language: 'ro' });
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/help/raportare">');
    expect(html).toContain(
      '<link rel="alternate" hreflang="en" href="https://example.test/help/raportare">',
    );
    expect(html).toContain('<html lang="ro">');
  });

  it('marks an address in a language no market offers noindex, without reading the page', async () => {
    const asked: Asked = { address: null, place: null };
    for (const address of ['/da', '/nb/help/ajutor']) {
      const response = await handleWebsitePage(
        new Request(`https://example.test${address}`),
        fakeHost(romanianHome, asked),
      );
      expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
      expect(await response.text()).not.toContain('og:title');
    }
    expect(asked.address).toBeNull();
  });

  it('marks an unknown help page noindex and writes no tags', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/help/nu-exista'),
      fakeHost(null),
    );
    const html = await response.text();
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(html).toContain('<title>Brand</title>');
    expect(html).not.toContain('og:title');
  });

  it('sends the home page as it is when there is no live home page yet', async () => {
    const response = await handleWebsitePage(new Request('https://example.test/'), fakeHost(null));
    expect(response.headers.get('X-Robots-Tag')).toBeNull();
    expect(await response.text()).toBe(indexHtml);
  });

  it('still sends the page, unchanged, when the database can’t be reached', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/'),
      fakeHost(new Error('offline')),
    );
    expect(response.status).toBe(200);
    expect(await response.text()).toBe(indexHtml);
  });

  it('leaves every other address alone', async () => {
    const response = await handleWebsitePage(
      new Request('https://example.test/discover'),
      fakeHost(romanianHome),
    );
    expect(await response.text()).toBe(indexHtml);
    expect(response.headers.get('ETag')).toBe('"abc"');
  });
});
