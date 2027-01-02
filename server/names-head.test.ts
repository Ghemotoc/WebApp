/**
 * Tests for the first HTML of the names' pages (S1-E3-28): its title, its words, its links, its
 * addresses for search engines, and what happens without names or without the database.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { fetchNamesHead, handleNamesPage, parseNamesAddress } from './names-head';

const index =
  '<html lang="en"><head><title>Site</title><meta property="og:site_name" content="Site" /></head>' +
  '<body><div id="root"></div></body></html>';

const settings = { supabaseUrl: 'https://database.example', anonKey: 'public' };

/** How the database names Swedish. */
const swedish = {
  slug: 'swedish',
  label: 'Swedish',
  names: 'Swedish names',
  first_many: 'Swedish first names',
  last_many: 'Swedish last names',
};

/** A list as character_names_list() answers it. */
const letterList = {
  language: swedish,
  letters: ['a', 'y', 'a-ring'],
  letter: 'y',
  page: 1,
  pages: [
    { page: 1, starts_with: 'Yl' },
    { page: 2, starts_with: 'Yv' },
  ],
  names: [
    { name: 'Ylva', meaning: 'She-wolf' },
    { name: 'Yngve <b>', meaning: null },
  ],
  is_worth_listing: true,
  has_meanings: true,
};

/** The main page as character_names_page() answers it. */
const mainPage = {
  language: null,
  languages: [
    { slug: 'swedish', label: 'Swedish' },
    { slug: 'not-known', label: null },
  ],
  language_count: 1,
  card: { name: 'Ylva', meaning: 'She-wolf' },
  names: [{ name: 'Saga', meaning: null }],
  list: null,
  has_meanings: true,
  has_uncertain: false,
};

/**
 * Asks for one address while the database gives one answer.
 *
 * @param path - the address
 * @param answer - what the database says, or an error to throw
 * @returns the page
 */
function answerFor(path: string, answer: unknown): Promise<Response> {
  vi.stubGlobal('fetch', async () => {
    if (answer instanceof Error) throw answer;
    return Response.json(answer);
  });
  return handleNamesPage(new Request(`https://site.example${path}`), {
    fetchIndexHtml: async () => new Response(index, { headers: { 'Content-Type': 'text/html' } }),
    findOpenLanguages: async () => ['en', 'ro', 'sv'],
    findHead: (address) => fetchNamesHead(settings, address),
  });
}

describe("the first HTML of the names' pages", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('reads the page and its language from the address', () => {
    expect(parseNamesAddress('/ro/character-names/swedish/t/2')).toEqual({
      kind: 'first',
      languageSlug: 'swedish',
      letter: 't',
      page: 2,
      language: 'ro',
    });
    expect(parseNamesAddress('/character-names/swedish/T!')).toBeNull();
  });

  it('holds the names, a link to each language and the questions on the main page', async () => {
    const html = await (await answerFor('/character-names', mainPage)).text();
    expect(html).toContain('Character name generator');
    expect(html).toContain('<li>Ylva: She-wolf</li><li>Saga</li>');
    expect(html).toContain('<a href="/character-names/swedish">Swedish</a>');
    expect(html).toContain('Are these real names?');
    expect(html).toContain('<link rel="canonical" href="https://site.example/character-names"');
    expect(html).toContain('href="https://site.example/ro/character-names"');
  });

  it('speaks of meanings and uncertain origins only when a name has one', async () => {
    const withMeanings = await (await answerFor('/character-names', mainPage)).text();
    expect(withMeanings).toContain('real names and meanings');
    expect(withMeanings).not.toContain('The origin isn’t certain');
    const uncertain = { ...mainPage, has_uncertain: true };
    expect(await (await answerFor('/character-names', uncertain)).text()).toContain(
      'The origin isn’t certain',
    );
    const plain = { ...mainPage, has_meanings: false, card: mainPage.names[0] };
    expect(await (await answerFor('/character-names', plain)).text()).not.toMatch(/meaning/i);
  });

  it("links a letter's page to the other letters and pages, and never trusts a name as HTML", async () => {
    const html = await (await answerFor('/character-names/swedish/y', letterList)).text();
    expect(html).toContain('<a href="/character-names/swedish/a-ring">Å</a>');
    expect(html).toContain('<a href="/character-names/swedish/y/2">Yv</a>');
    expect(html).toContain('<li>Yngve &lt;b&gt;</li>');
    expect(html).not.toContain('noindex');
  });

  it('points a list with too few meanings to its English page', async () => {
    const few = { ...letterList, is_worth_listing: false };
    const html = await (await answerFor('/ro/character-names/swedish/y', few)).text();
    expect(html).toContain(
      '<link rel="canonical" href="https://site.example/character-names/swedish/y"',
    );
    expect(html).not.toContain('hreflang');
    expect(html).not.toContain('noindex');
  });

  it("says that a page isn't here when there are no names", async () => {
    const html = await (await answerFor('/character-names/klingon', null)).text();
    expect(html).toContain('noindex');
    expect(html).not.toContain('<li>');
  });

  it('still loads when the database cannot be reached', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const answer = await answerFor('/character-names', new Error('no answer'));
    expect(answer.status).toBe(200);
    expect(await answer.text()).toContain('<div id="root">');
  });

  it('leads a closed language to the plain page', async () => {
    const answer = await answerFor('/fr/character-names/swedish', mainPage);
    expect(answer.headers.get('Location')).toContain('/character-names/swedish');
  });

  it('shows the link picture of first or last names, in the page’s language (S1-E18-65)', async () => {
    const first = await (await answerFor('/ro/character-names', mainPage)).text();
    expect(first).toContain(
      'og:image" content="https://site.example/link-previews/pages/firstNames-ro-',
    );
    const last = await (await answerFor('/character-last-names/swedish/y', letterList)).text();
    expect(last).toContain(
      'og:image" content="https://site.example/link-previews/pages/lastNames-en-',
    );
  });

  it('gives last names their own addresses, words and question (S1-E3-34)', async () => {
    const html = await (await answerFor('/character-last-names', mainPage)).text();
    expect(html).toContain('<a href="/character-last-names/swedish">Swedish</a>');
    expect(html).toContain('href="https://site.example/ro/character-last-names"');
    expect(html).toContain('Can I use a surname in my story?');
    expect(html).not.toContain('Can I use a name in my story?');
    const letter = await (await answerFor('/character-last-names/swedish/y', letterList)).text();
    expect(letter).toContain('Swedish last names that start with Y');
    expect(letter).toContain('<a href="/character-last-names/swedish/y/2">Yv</a>');
  });
});
