/**
 * Tests for the category and tag pages' search words (bundle SEO-FIX-5): made from the database,
 * so a new category or tag gets them by itself, with noindex while a tag has too few stories.
 */
import { describe, expect, it } from 'vitest';

import { appPagePathIn } from './app-page-language';
import {
  handleListPage,
  listPageDescription,
  listPageName,
  listPagePath,
  listPageSearchName,
  parseListPageAddress,
  type ListPageHead,
} from './list-page-head';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A category with listed stories, as story_list_search_head() would describe it. */
const poetry: ListPageHead = {
  kind: 'category',
  key: 'poetry',
  name: null,
  language: 'ro',
  form: 'poetry',
  storyCount: 2,
  line: null,
  isListed: true,
  stories: [
    { title: 'Ploi de mai', slug: 'ploi-de-mai', languageCode: 'ro' },
    { title: 'Luceafărul <1>', slug: 'luceafarul', languageCode: 'ro' },
  ],
};

/** A tag with fewer stories than the minimum. */
const thinTag: ListPageHead = {
  kind: 'tag',
  key: 'set in Romania',
  name: 'set in Romania',
  language: 'ro',
  form: 'any',
  storyCount: 2,
  line: null,
  isListed: false,
  stories: [{ title: 'Ploi de mai', slug: 'ploi-de-mai', languageCode: 'ro' }],
};

/** A genre with enough listed stories (SEO-FIX-6): its name comes from the database. */
const familySaga: ListPageHead = {
  kind: 'genre',
  key: 'family_saga',
  name: 'Saga de familie',
  language: 'ro',
  form: 'fiction',
  storyCount: 6,
  line: null,
  isListed: true,
  stories: [{ title: 'Ploi de mai', slug: 'ploi-de-mai', languageCode: 'ro' }],
};

/**
 * A host that hands out the small index.html and the given head.
 *
 * @param head - what the database answers, or 'down' for a database that can't be reached
 * @returns the host
 */
function hostWith(head: ListPageHead | null | 'down') {
  return {
    fetchIndexHtml: async () =>
      new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } }),
    findHead: async () => {
      if (head === 'down') throw new Error('offline');
      return head;
    },
  };
}

/**
 * The <title> text of a page.
 *
 * @param html - the page
 * @returns the title's text
 */
function titleOf(html: string): string {
  return /<title[^>]*>([^<]*)<\/title>/.exec(html)?.[1] ?? '';
}

describe('parseListPageAddress', () => {
  it('reads a category slug and a decoded tag', () => {
    expect(parseListPageAddress('/discover/c/poetry')).toEqual({
      kind: 'category',
      key: 'poetry',
      language: 'en',
    });
    expect(parseListPageAddress('/ro/discover/c/poetry')).toEqual({
      kind: 'category',
      key: 'poetry',
      language: 'ro',
    });
    expect(parseListPageAddress('/sv/discover/c/poetry')).toEqual({
      kind: 'category',
      key: 'poetry',
      language: 'sv',
    });
    expect(parseListPageAddress('/discover/t/set%20in%20Romania/')).toEqual({
      kind: 'tag',
      key: 'set in Romania',
      language: 'en',
    });
  });

  it('leaves every other address alone', () => {
    expect(parseListPageAddress('/discover')).toBeNull();
    expect(parseListPageAddress('/discover/all/popular')).toBeNull();
    expect(parseListPageAddress('/discover/c/Poe<try')).toBeNull();
    expect(parseListPageAddress('/discover/t/%E0%A4%A')).toBeNull();
  });
});

describe('the words', () => {
  it('names a category in Romanian and a tag with its "#"', () => {
    expect(listPageName(poetry)).toBe('Poezie');
    expect(listPageName(thinTag)).toBe('#set in Romania');
  });

  it('gives a new category with no name yet its slug, spaced', () => {
    expect(listPageName({ ...poetry, key: 'short_stories' })).toBe('short stories');
  });

  it('adds the newest titles to the sentence while it stays within 155 characters', () => {
    const description = listPageDescription(poetry, 'Brand');
    // SEARCHWORDS-1: every word people search poetry with; S1-E18-53: "poezie" is said already.
    expect(description).toContain(
      'Poezie: poezii, versuri și volume de poezie de citit gratuit pe Brand',
    );
    expect(description).toContain('Ploi de mai, Luceafărul <1>');
    expect(description.length).toBeLessThanOrEqual(155);
  });

  it("uses staff's line when there is one", () => {
    expect(listPageDescription({ ...poetry, line: 'Versuri scurte.' }, 'Brand')).toBe(
      'Versuri scurte.',
    );
  });

  it('points the canonical link at the tag as first written, encoded like the app', () => {
    expect(listPagePath(thinTag)).toBe('/discover/t/set%20in%20Romania');
  });
});

describe('handleListPage', () => {
  it('gives a category page a 50 to 60 character title, its words and its story links', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/c/poetry?utm_source=x'),
      hostWith(poetry),
    );
    const html = await response.text();
    expect(titleOf(html)).toBe('Poezie: poezii și versuri · De citit gratuit · Brand');
    expect(html).toContain(
      '<link rel="canonical" href="https://example.test/ro/discover/c/poetry">',
    );
    expect(html).toContain('<h1>Poezie</h1>');
    expect(html).toContain('<a href="/s/ploi-de-mai">Ploi de mai</a>');
    expect(html).toContain('Luceafărul &lt;1&gt;');
    expect(html).not.toContain('noindex');
  });

  it('keeps a thin tag page out of search engines and adds no words', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/t/set%20in%20Romania'),
      hostWith(thinTag),
    );
    const html = await response.text();
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(html).toContain('<meta name="robots" content="noindex">');
    expect(html).toContain('<div id="root"></div>');
  });

  it('forwards the other English spelling of a tag to its own address, in each language', async () => {
    const humor: ListPageHead = { ...thinTag, key: 'Humor', name: 'Humor', language: 'en' };
    const english = await handleListPage(
      new Request('https://example.test/discover/t/Humour?sort=new'),
      hostWith(humor),
    );
    expect(english.status).toBe(301);
    expect(english.headers.get('Location')).toBe('/discover/t/Humor?sort=new');
    const romanian = await handleListPage(
      new Request('https://example.test/ro/discover/t/humour'),
      hostWith({ ...humor, language: 'ro' }),
    );
    expect(romanian.headers.get('Location')).toBe('/ro/discover/t/Humor');
  });

  it('forwards the address of a tag that was joined into another one to the tag that stayed', async () => {
    // S1-E18-39: the database answers for the old Romanian tag with the joined tag.
    const winter: ListPageHead = { ...thinTag, key: 'winter', name: 'Iarnă', language: 'ro' };
    const answer = await handleListPage(
      new Request('https://example.test/ro/discover/t/iarn%C4%83'),
      hostWith(winter),
    );
    expect(answer.status).toBe(301);
    expect(answer.headers.get('Location')).toBe('/ro/discover/t/winter');
  });

  it('opens a tag typed with other capitals, accents or spaces without a forward', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/t/SET%20%20in%20rom%C3%A2nia'),
      hostWith(thinTag),
    );
    expect(response.status).toBe(200);
  });

  it('says noindex for a category or tag that does not exist', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/t/nimic'),
      hostWith(null),
    );
    // S1-E1-13: there is no such page, so the answer is a real 404.
    expect(response.status).toBe(404);
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('still sends the page, unchanged, when the database cannot be reached', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/c/poetry'),
      hostWith('down'),
    );
    expect(await response.text()).toBe(indexHtml);
  });
});

describe('genre pages (SEO-FIX-6)', () => {
  it('reads a genre slug and refuses anything a genre slug cannot be', () => {
    expect(parseListPageAddress('/discover/g/family_saga')).toEqual({
      kind: 'genre',
      key: 'family_saga',
      language: 'en',
    });
    expect(parseListPageAddress('/discover/g/Family-Saga')).toBeNull();
  });

  it('names the page and writes its sentence from the database, with no hand-written words', () => {
    expect(listPageName(familySaga)).toBe('Saga de familie');
    expect(listPageName({ ...familySaga, name: null })).toBe('family saga');
    expect(listPageDescription(familySaga, 'Brand')).toContain(
      'Saga de familie: povești, proză scurtă, nuvele, romane și cărți de citit gratuit pe Brand',
    );
    expect(listPagePath(familySaga)).toBe('/discover/g/family_saga');
  });

  it('gives a genre page a 50 to 60 character title, its canonical link and story links', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/g/family_saga'),
      hostWith(familySaga),
    );
    const html = await response.text();
    const title = titleOf(html);
    expect(title.startsWith('Saga de familie: povești și romane · ')).toBe(true);
    expect(title.length).toBeGreaterThanOrEqual(50);
    expect(title.length).toBeLessThanOrEqual(60);
    expect(html).toContain(
      '<link rel="canonical" href="https://example.test/ro/discover/g/family_saga">',
    );
    expect(html).toContain('<a href="/s/ploi-de-mai">Ploi de mai</a>');
    expect(html).not.toContain('noindex');
  });

  it('keeps a genre with too few stories out of search engines', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/g/family_saga'),
      hostWith({ ...familySaga, isListed: false, storyCount: 2 }),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });
});

describe('list pages by language (LANG-2)', () => {
  it('writes the English page at the plain address with the words people search for', async () => {
    const english: ListPageHead = { ...poetry, language: 'en' };
    const response = await handleListPage(
      new Request('https://example.test/discover/c/poetry'),
      hostWith(english),
    );
    const html = await response.text();
    expect(html).toContain('<html lang="en">');
    expect(html).toContain('<link rel="canonical" href="https://example.test/discover/c/poetry">');
    expect(html).toContain(
      '<link rel="alternate" hreflang="ro" href="https://example.test/ro/discover/c/poetry">',
    );
    expect(html).toContain(
      '<link rel="alternate" hreflang="x-default" href="https://example.test/discover/c/poetry">',
    );
    expect(listPageDescription(english, 'Brand')).toContain(
      'Poetry: poems, verse and poetry collections to read free online on Brand',
    );
    expect(titleOf(html)).toBe('Poetry: poems and verse · Read free online · Brand');
  });
});

describe('form words (SEARCHWORDS-1)', () => {
  it('names a fiction genre with every prose word, whatever length its stories reach', () => {
    const romance: ListPageHead = { ...familySaga, name: 'Romance', language: 'en' };
    expect(listPageSearchName(romance)).toBe('Romance: stories and novels');
    // S1-E18-40: French sets a space that never breaks before the colon.
    expect(listPageSearchName({ ...romance, name: 'Mystère', language: 'fr' })).toBe(
      'Mystère\u00a0: histoires et romans',
    );
    expect(listPageDescription(romance, 'Brand')).toContain(
      'Romance: stories, short stories, novellas, novels and books to read free online',
    );
  });

  it('names a play and a non-fiction page with their own words', () => {
    expect(
      listPageSearchName({ ...familySaga, name: 'Comedy', form: 'drama', language: 'en' }),
    ).toBe('Comedy: plays and scripts');
    expect(
      listPageSearchName({ ...familySaga, name: 'Memoir', form: 'nonfiction', language: 'en' }),
    ).toBe('Memoir: essays and memoirs');
  });

  it('leaves a tag page and a genre of unknown form with the name alone', () => {
    expect(listPageSearchName(thinTag)).toBe('#set in Romania');
    expect(listPageSearchName({ ...familySaga, form: 'any' })).toBe('Saga de familie');
  });
});

describe('genre words (SEARCHWORDS-2)', () => {
  it('gives romance the words people search with: romance novels and love stories', () => {
    const romance: ListPageHead = {
      ...familySaga,
      key: 'romance',
      name: 'Romance',
      language: 'en',
    };
    expect(listPageDescription(romance, 'Brand')).toContain(
      'Romance: romance novels, love stories, short romance stories and books to read free online',
    );
  });

  it('finds "sad poems" on the elegies page, in both languages', () => {
    const elegies: ListPageHead = { ...familySaga, key: 'elegies', form: 'poetry' };
    expect(listPageDescription({ ...elegies, name: 'Elegies', language: 'en' }, 'Brand')).toContain(
      'sad poems',
    );
    expect(listPageDescription({ ...elegies, name: 'Elegii', language: 'ro' }, 'Brand')).toContain(
      'poezii triste',
    );
  });

  it('falls back to the form words for a genre without words of its own', () => {
    expect(listPageDescription(familySaga, 'Brand')).toContain('povești');
    expect(listPageDescription(familySaga, 'Brand')).not.toContain('{{forms}}');
  });
});

describe('mood pages (MOODS-3)', () => {
  /** A mood page in English with one listed story. */
  const sad: ListPageHead = {
    ...familySaga,
    kind: 'mood',
    key: 'sad',
    name: 'Sad',
    language: 'en',
    form: 'any',
    isListed: true,
  };

  it('reads a mood address in both languages and refuses a key that is no mood key', () => {
    expect(parseListPageAddress('/discover/m/sad')).toEqual({
      kind: 'mood',
      key: 'sad',
      language: 'en',
    });
    expect(parseListPageAddress('/ro/discover/m/feel_good')).toEqual({
      kind: 'mood',
      key: 'feel_good',
      language: 'ro',
    });
    expect(parseListPageAddress('/discover/m/Sad!')).toBeNull();
  });

  it('names the page "Sad: stories and poems" and links it at /discover/m/sad', () => {
    expect(listPageSearchName(sad)).toBe('Sad: stories and poems');
    expect(listPageSearchName({ ...sad, name: 'Trist', language: 'ro' })).toBe(
      'Trist: povești și poezii',
    );
    expect(listPagePath(sad)).toBe('/discover/m/sad');
  });

  it('describes the sad page with the words people search with: sad stories and sad poems', () => {
    const description = listPageDescription(sad, 'Brand');
    expect(description).toContain('sad stories, sad poems');
    expect(description).toContain('read free online');
    expect(listPageDescription({ ...sad, name: 'Trist', language: 'ro' }, 'Brand')).toContain(
      'poezii triste',
    );
  });
});

/** A saved search with one story (SAVED-1): its words come ready from the database's names. */
const sadPoems: ListPageHead = {
  kind: 'saved',
  key: 'poetry/sad',
  name: 'Poetry · Sad',
  language: 'en',
  form: 'poetry',
  storyCount: 1,
  line: null,
  isListed: true,
  stories: [{ title: 'Ploi de mai', slug: 'ploi-de-mai', languageCode: 'ro' }],
  searchName: 'Sad poems and verse',
};

describe('saved-search pages (SAVED-1)', () => {
  it('reads two or three slugs after /discover/ and leaves the named pages alone', () => {
    expect(parseListPageAddress('/ro/discover/poetry/sad')).toEqual({
      kind: 'saved',
      key: 'poetry/sad',
      language: 'ro',
    });
    expect(parseListPageAddress('/discover/fiction/romance/sad')).toEqual({
      kind: 'saved',
      key: 'fiction/romance/sad',
      language: 'en',
    });
    expect(parseListPageAddress('/discover/all/popular')).toBeNull();
    expect(parseListPageAddress('/discover/a/b/c/d')).toBeNull();
  });

  it('titles the page with the words people type, links its stories and points the canonical link at its one address', async () => {
    const response = await handleListPage(
      new Request('https://example.test/discover/poetry/sad'),
      hostWith(sadPoems),
    );
    const html = await response.text();
    expect(titleOf(html).startsWith('Sad poems and verse')).toBe(true);
    expect(html).toContain(
      '<link rel="canonical" href="https://example.test/discover/poetry/sad">',
    );
    expect(html).toContain('<a href="/s/ploi-de-mai">Ploi de mai</a>');
    expect(html).not.toContain('noindex');
    expect(listPagePath(sadPoems)).toBe('/discover/poetry/sad');
  });

  it('points a longer address with the same works at the shorter one in every language (S1-E5-45)', async () => {
    // The database answers "plays/sad" for "plays/plays/sad" while both hold the same works.
    const sadPlays = { ...sadPoems, key: 'plays/sad', searchName: 'Sad plays' };
    const response = await handleListPage(
      new Request('https://example.test/discover/plays/plays/sad'),
      hostWith(sadPlays),
    );
    const html = await response.text();
    expect(response.status).toBe(200);
    expect(html).toContain('<link rel="canonical" href="https://example.test/discover/plays/sad">');
    expect(html).toContain('href="https://example.test/ro/discover/plays/sad"');
    expect(html).not.toContain('/discover/plays/plays/sad');
  });

  it('heads the page with the search words, not the labels joined by a dot (SEO-PASS-1)', async () => {
    const response = await handleListPage(
      new Request('https://example.test/discover/poetry/sad'),
      hostWith(sadPoems),
    );
    const html = await response.text();
    expect(html).toContain('<h1>Sad poems and verse</h1>');
    expect(html).not.toContain('·</h1>');
  });

  it('lists a page from one story but keeps an empty one out of search engines', async () => {
    const response = await handleListPage(
      new Request('https://example.test/discover/poetry/sad'),
      hostWith({ ...sadPoems, storyCount: 0, isListed: false, stories: [] }),
    );
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });
});

describe('structured data on list pages (SEO-PASS-1)', () => {
  /** Reads the page's one JSON-LD block, or null when it has none. */
  function dataOf(html: string): Record<string, unknown> | null {
    const match = /<script type="application\/ld\+json">(.*?)<\/script>/.exec(html);
    return match === null ? null : (JSON.parse(match[1] ?? 'null') as Record<string, unknown>);
  }

  it('says a listed page is a collection of its stories, under Read, on the one website', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/c/poetry'),
      hostWith(poetry),
    );
    const data = dataOf(await response.text());
    expect(data).toMatchObject({
      '@type': 'CollectionPage',
      url: 'https://example.test/ro/discover/c/poetry',
      inLanguage: 'ro',
      isPartOf: { '@id': 'https://example.test/#website' },
      mainEntity: { '@type': 'ItemList' },
    });
    const items = (data?.mainEntity as { itemListElement: { url: string }[] }).itemListElement;
    expect(items[0]?.url).toBe('https://example.test/s/ploi-de-mai');
    const crumbs = (data?.breadcrumb as { itemListElement: { name: string }[] }).itemListElement;
    expect(crumbs.map((crumb) => crumb.name)).toEqual(['Brand', 'Citește', 'Poezie']);
  });

  it('keeps a page search engines may not list free of structured data', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/t/set%20in%20Romania'),
      hostWith(thinTag),
    );
    expect(dataOf(await response.text())).toBeNull();
  });

  it('writes no "<" a title could use to close the script', async () => {
    const response = await handleListPage(
      new Request('https://example.test/ro/discover/c/poetry'),
      hostWith(poetry),
    );
    const html = await response.text();
    const block = /<script type="application\/ld\+json">(.*?)<\/script>/.exec(html)?.[1] ?? '';
    expect(block).not.toContain('<');
    expect(block).toContain('\\u003c1>');
  });
});

describe('lists people search for examples of (S1-E5-36)', () => {
  type Language = ListPageHead['language'];
  const genre = (key: string, language: Language, name: string): ListPageHead => ({
    ...familySaga,
    key,
    language,
    name,
    form: key === 'fables' ? 'fiction' : 'poetry',
  });

  it('says "examples" in the title and the description', () => {
    const sonnets = genre('sonnets', 'en', 'Sonnets');
    expect(listPageSearchName(sonnets)).toBe('Sonnets: poems and examples');
    expect(listPageDescription(sonnets, 'Brand')).toContain(
      'Sonnets: sonnet poems and sonnet examples to read free online on Brand',
    );
  });

  // The names of the lists as the site shows them; Haiku is the same in every language.
  it.each<[Language, string, string, RegExp]>([
    ['en', 'Sonnets', 'Fables', /examples/],
    ['ro', 'Sonete', 'Fabule', /exemple/],
    ['sv', 'Sonetter', 'Fabler', /exempel/],
    ['nb', 'Sonetter', 'Fabler', /eksempler/],
    ['da', 'Sonetter', 'Fabler', /eksempler/],
    ['de', 'Sonette', 'Fabeln', /Beispiele/],
    ['fr', 'Sonnets', 'Fables', /exemples/],
    ['es', 'Sonetos', 'Fábulas', /ejemplos/],
    ['it', 'Sonetti', 'Favole', /esempi/],
    ['pt', 'Sonetos', 'Fábulas', /exemplos/],
  ])(
    'fits in 60 characters in %s and never says classic',
    async (language, sonnets, fables, word) => {
      const pages = [
        genre('sonnets', language, sonnets),
        genre('fables', language, fables),
        genre('haiku', language, 'Haiku'),
      ];
      for (const page of pages) {
        const response = await handleListPage(
          new Request(`https://example.test${appPagePathIn(language, listPagePath(page))}`),
          {
            // A name as long as the site's real one.
            fetchIndexHtml: async () => new Response(indexHtml.replace('Brand', 'Brandnew')),
            findHead: async () => page,
            findOpenLanguages: async () => [language],
          },
        );
        const title = titleOf(await response.text());
        expect(title).toMatch(word);
        expect(title.length).toBeLessThanOrEqual(60);
        const words = `${title} ${listPageDescription(page, 'Brand')}`;
        expect(words).toMatch(word);
        expect(words).not.toMatch(/classic|clasic|klassi|clássic/i);
      }
    },
  );
});
