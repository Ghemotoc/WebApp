/**
 * Tests for shared landing pages' link previews (story S1-E11-14 criterion 13; bundle
 * CONTESTS-13a2c).
 */
import { describe, expect, it } from 'vitest';

import {
  handleLandingLink,
  landingPreviewFrom,
  parseLandingAddress,
  type LandingLinkHost,
  type LandingPreview,
} from './landing-preview';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A host that serves indexHtml and answers with the given preview (or throws). */
function fakeHost(preview: LandingPreview | null | Error): LandingLinkHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml, { headers: { ETag: '"abc"' } }),
    findPreview: async () => {
      if (preview instanceof Error) throw preview;
      return preview;
    },
  };
}

describe('parseLandingAddress', () => {
  it('reads the name of a page at /c/<name>, with or without a final slash', () => {
    expect(parseLandingAddress('/c/concursul-de-toamna')).toBe('concursul-de-toamna');
    expect(parseLandingAddress('/c/concursul-de-toamna/')).toBe('concursul-de-toamna');
  });

  it('refuses other addresses and names that aren’t page names', () => {
    expect(parseLandingAddress('/s/statia-meteo')).toBeNull();
    expect(parseLandingAddress('/c/')).toBeNull();
    expect(parseLandingAddress('/c/Big<Name>')).toBeNull();
    expect(parseLandingAddress('/c/one/two')).toBeNull();
  });
});

describe('landingPreviewFrom', () => {
  it('takes the hero’s Romanian title and introduction and the theme’s colour', () => {
    const preview = landingPreviewFrom({
      content: {
        theme: 'sage',
        blocks: [{ kind: 'hero', ro: { title: 'Săptămâna poeziei', intro: 'Un poem pe zi.' } }],
      },
    });
    expect(preview).toEqual({
      title: 'Săptămâna poeziei',
      description: 'Un poem pe zi.',
      colour: 'sage',
      isHidden: false,
      visible: { heading: 'Săptămâna poeziei', intro: 'Un poem pe zi.', parts: [] },
    });
  });

  it('uses the Romanian search words staff wrote, and their "hide" switch (S1-E11-38)', () => {
    const preview = landingPreviewFrom({
      content: {
        theme: 'sage',
        blocks: [{ kind: 'hero', ro: { title: 'Săptămâna poeziei', intro: 'Un poem pe zi.' } }],
        search: { hidden: true, ro: { title: 'Concurs de poezie', description: '' } },
      },
    });
    expect(preview).toEqual({
      title: 'Concurs de poezie',
      description: 'Un poem pe zi.',
      colour: 'sage',
      isHidden: true,
      // The page's own words, never the search title, go into the first HTML.
      visible: { heading: 'Săptămâna poeziei', intro: 'Un poem pe zi.', parts: [] },
    });
  });

  it('reads the English hero and search words for English, and Romanian when English is empty', () => {
    const row = {
      content: {
        theme: 'sage',
        blocks: [
          {
            kind: 'hero',
            ro: { title: 'Aplicațiile', intro: 'Pe telefon.' },
            en: { title: 'The apps', intro: 'On your phone.' },
          },
        ],
        search: { en: { title: 'Get the apps', description: '' } },
      },
    };
    expect(landingPreviewFrom(row, 'en')).toMatchObject({
      title: 'Get the apps',
      description: 'On your phone.',
      visible: { heading: 'The apps', intro: 'On your phone.' },
    });
    const romanianOnly = {
      content: { blocks: [{ kind: 'hero', ro: { title: 'Aplicațiile', intro: 'Pe telefon.' } }] },
    };
    expect(landingPreviewFrom(romanianOnly, 'en')?.title).toBe('Aplicațiile');
  });

  it('shortens a long introduction at a word', () => {
    const preview = landingPreviewFrom({
      content: {
        theme: 'plum',
        blocks: [{ kind: 'hero', ro: { title: 'T', intro: 'cuvânt '.repeat(60) } }],
      },
    });
    expect(preview?.description.length).toBeLessThanOrEqual(201);
    expect(preview?.description.endsWith('…')).toBe(true);
  });

  it('a page without a hero title has no preview', () => {
    expect(landingPreviewFrom({ content: { theme: 'plum', blocks: [] } })).toBeNull();
  });
});

describe('handleLandingLink', () => {
  it('a page with a drawn card shows the card, large, with its own alt text (NEWLOOK-13b)', async () => {
    const card = { url: 'https://db.example.test/landing-ro.png', alt: 'Poezie pe Example.' };
    const response = await handleLandingLink(
      new Request('https://example.test/ro/c/poezie'),
      fakeHost({ title: 'Poezie', description: '', colour: 'gold', isHidden: false, card }),
    );
    const html = await response.text();
    expect(html).toContain(
      '<meta property="og:image" content="https://db.example.test/landing-ro.png">',
    );
    expect(html).toContain('<meta property="og:image:width" content="1200">');
    expect(html).toContain('<meta property="og:image:alt" content="Poezie pe Example.">');
    expect(html).toContain('<meta name="twitter:card" content="summary_large_image">');
    expect(html).not.toContain('/link-previews/gold.png');
  });

  it('a live page gets its title, the Open Graph tags and the theme’s picture, all escaped', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/c/poezie?utm=x'),
      fakeHost({
        title: 'Poezie <script>',
        description: 'Scrie "azi".',
        colour: 'gold',
        isHidden: false,
      }),
    );
    const html = await response.text();
    // SEO-FIX-4: the site's name follows a short title.
    expect(html).toContain('<title>Poezie &lt;script&gt; · Brand</title>');
    // SEO-FIX-1: the older address names the page with its place, for visitors from anywhere.
    expect(html).toContain('<meta property="og:url" content="https://example.test/c/poezie">');
    expect(html).toContain('/link-previews/gold.png');
    // S1-E11-39: the colour card's alt text names the page it stands for.
    expect(html).toContain('<meta property="og:image:alt" content="Poezie &lt;script&gt;">');
    expect(html).toContain('content="Scrie &quot;azi&quot;."');
    expect(html).toContain('<meta property="og:site_name" content="Brand">');
    // The page's one address, without the tracking query (S1-E11-38).
    expect(html).toContain('<link rel="canonical" href="https://example.test/c/poezie">');
    expect(response.headers.get('X-Robots-Tag')).toBeNull();
    expect(response.headers.get('ETag')).toBeNull();
  });

  it('a page staff hid from search engines still previews, with noindex (S1-E11-38)', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/c/poezie'),
      fakeHost({ title: 'Poezie', description: '', colour: 'gold', isHidden: true }),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    const html = await response.text();
    expect(html).toContain('<meta property="og:title" content="Poezie">');
    expect(html).toContain('<meta name="robots" content="noindex">');
  });

  it('an unknown or archived page is noindex', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/c/nimic'),
      fakeHost(null),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(await response.text()).toContain('<meta name="robots" content="noindex">');
  });

  it('when the database can’t be reached, the page still loads without tags', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/c/poezie'),
      fakeHost(new Error('down')),
    );
    expect(await response.text()).toBe(indexHtml);
  });

  it('an address with a place reads its language, names itself canonical and writes the hero as text', async () => {
    const asked: string[] = [];
    const host: LandingLinkHost = {
      fetchIndexHtml: async () => new Response(indexHtml),
      findPreview: async (_slug, language) => {
        asked.push(language);
        return {
          title: 'Aplicațiile',
          description: 'Pe telefon.',
          colour: 'plum',
          isHidden: false,
          visible: { heading: 'Aplicațiile', intro: 'Pe telefon <azi>.' },
        };
      },
    };
    const response = await handleLandingLink(
      new Request('https://example.test/ro/c/partners/'),
      host,
    );
    const html = await response.text();
    expect(asked).toEqual(['ro']);
    expect(html).toContain('<html lang="ro">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/ro/c/partners">');
    expect(html).toContain(
      '<div id="root"><main><h1>Aplicațiile</h1><p>Pe telefon &lt;azi&gt;.</p></main></div>',
    );
  });

  it('a page that rests forwards to the home page in the same language, for now (S1-E20-19)', async () => {
    const host: LandingLinkHost = {
      fetchIndexHtml: async () => new Response(indexHtml),
      findPreview: async () => {
        throw new Error('a page that rests is never read');
      },
    };
    const forwards = [
      ['/c/apps', '/'],
      ['/c/apps/', '/'],
      ['/ro/c/apps?ref=a', '/ro?ref=a'],
    ];
    for (const [address, home] of forwards) {
      const response = await handleLandingLink(new Request(`https://example.test${address}`), host);
      expect(response.status).toBe(302);
      expect(response.headers.get('Location')).toBe(home);
    }
  });

  it('a language the page isn’t complete in reads the English words and names the English address', async () => {
    const asked: string[] = [];
    const host: LandingLinkHost = {
      fetchIndexHtml: async () => new Response(indexHtml),
      findPreview: async (_slug, language) => {
        asked.push(language);
        return { title: 'The apps', description: '', colour: 'plum', isHidden: false };
      },
    };
    const english = await handleLandingLink(new Request('https://example.test/c/partners'), host);
    const swedish = await handleLandingLink(
      new Request('https://example.test/sv/c/partners'),
      host,
    );
    expect(asked).toEqual(['en', 'sv']);
    expect(await english.text()).toContain('<html lang="en">');
    const swedishHtml = await swedish.text();
    expect(swedishHtml).toContain('<html lang="en">');
    expect(swedishHtml).toContain('<link rel="canonical" href="https://example.test/c/partners">');
    expect(swedishHtml).not.toContain('hreflang="sv"');
  });

  it('a language the page is complete in has its own address, words and links (S1-E18-21)', async () => {
    const preview = landingPreviewFrom(
      {
        languages: ['en', 'ro', 'sv'],
        content: {
          theme: 'plum',
          blocks: [
            {
              kind: 'hero',
              ro: { title: 'Aplicațiile', intro: 'Pe telefon.' },
              en: { title: 'The apps', intro: 'On a phone.' },
              sv: { title: 'Apparna', intro: 'På mobilen.' },
            },
          ],
        },
      },
      'sv',
    );
    const response = await handleLandingLink(
      new Request('https://example.test/sv/c/partners'),
      fakeHost(preview),
    );
    const html = await response.text();
    expect(html).toContain('<html lang="sv">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/sv/c/partners">');
    expect(html).toContain('hreflang="sv" href="https://example.test/sv/c/partners"');
    expect(html).toContain('<h1>Apparna</h1><p>På mobilen.</p>');
  });
});

describe('landingPreviewWithSiteName (ABOUT-3)', () => {
  it('puts the site’s name where staff wrote {{productName}}, in the head and the first HTML', async () => {
    const preview: LandingPreview = {
      title: 'About {{productName}}',
      description: 'Who makes {{productName}} and why.',
      colour: 'plum',
      isHidden: false,
      visible: { heading: 'About {{productName}}', intro: 'Why {{productName}} exists.' },
    };
    const response = await handleLandingLink(
      new Request('https://example.test/c/about'),
      fakeHost(preview),
    );
    const html = await response.text();
    expect(html).toContain('<meta property="og:title" content="About Brand">');
    expect(html).toContain('content="Who makes Brand and why."');
    expect(html).toContain('<h1>About Brand</h1><p>Why Brand exists.</p>');
    expect(html).not.toContain('{{productName}}');
  });
});

describe('the page’s own text in the first HTML (S1-E11-92)', () => {
  const row = {
    content: {
      theme: 'plum',
      blocks: [
        { kind: 'hero', en: { title: 'Plays', intro: 'Type a name.' } },
        {
          kind: 'picture_cards',
          en: { heading: 'For the stage', cards: 'A cast | Up to 60. | list | Mara ; Teo' },
        },
        {
          kind: 'questions',
          en: { heading: 'Before', items: [{ question: 'Free?', answer: '**Yes** <b>.' }] },
        },
      ],
    },
  };

  it('holds every block’s words, closed answers included, escaped and without marks', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/c/plays'),
      fakeHost(landingPreviewFrom(row, 'en')),
    );
    const html = await response.text();
    expect(html).toContain('<h2>For the stage</h2><h3>A cast</h3><p>Up to 60.</p><p>Mara, Teo</p>');
    expect(html).toContain('<h3>Free?</h3><p>Yes &lt;b&gt;.</p>');
  });

  it('opens a list with an ordinary link that stays in the page’s language (S1-E5-37)', async () => {
    const reading = {
      kind: 'more_links',
      de: { title: '', links: 'Fabeln | Kleine Geschichten | /discover/g/fables' },
    };
    const hero = { kind: 'hero', de: { title: 'Kreatives Schreiben', intro: 'Für Klassen.' } };
    const german = { languages: ['en', 'de'], content: { blocks: [hero, reading] } };
    const response = await handleLandingLink(
      new Request('https://example.test/de/c/teachers'),
      fakeHost(landingPreviewFrom(german, 'de')),
    );
    expect(await response.text()).toContain(
      '<h3><a href="/de/discover/g/fables">Fabeln</a></h3><p>Kleine Geschichten</p>',
    );
  });

  it('names the page in both languages, with English as the fallback', async () => {
    const response = await handleLandingLink(
      new Request('https://example.test/ro/c/plays'),
      fakeHost(landingPreviewFrom(row, 'en')),
    );
    const html = await response.text();
    expect(html).toContain('hreflang="en" href="https://example.test/c/plays"');
    expect(html).toContain('hreflang="ro" href="https://example.test/ro/c/plays"');
    expect(html).toContain('hreflang="x-default" href="https://example.test/c/plays"');
  });
});
