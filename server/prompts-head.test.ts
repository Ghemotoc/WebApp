/**
 * Tests for the first HTML of the writing prompts (S1-E11-129): its title, its words, its links, its
 * addresses for search engines, and what happens without prompts or without the database.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { fetchPromptsHead, handlePromptsPage, parsePromptsAddress } from './prompts-head';

const index =
  '<html lang="en"><head><title>Site</title><meta property="og:site_name" content="Site" /></head>' +
  '<body><div id="root"></div></body></html>';

const settings = { supabaseUrl: 'https://database.example', anonKey: 'public' };

/** A prompt as library_prompt_cards() answers it. */
const dragon = {
  name: 'The quiet dragon',
  words: 'A dragon moves in at the end of the street <b>.',
  address: 'the-quiet-dragon-2',
  writing_kind: 'story',
  topic: 'fantasy',
};

/** The main page as prompt_library_page() answers it. */
const mainPage = {
  card: dragon,
  week: { tag_name: 'New Year promise', words: 'A man is done with sugar.' },
  kinds: { story: [dragon] },
  topics: { story: { fantasy: 1 } },
};

/** A topic as prompt_library_list() answers it. */
const fantasyList = {
  prompts: [dragon],
  total: 43,
  topics: { story: { fantasy: 43, romance: 2 } },
  languages: ['en', 'ro'],
};

/** One prompt as library_prompt_page() answers it. */
const onePrompt = {
  prompt: dragon,
  stories: [{ slug: 'number-14', title: 'Number 14' }],
  is_worth_listing: true,
  languages: ['en', 'ro'],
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
  return handlePromptsPage(new Request(`https://site.example${path}`), {
    fetchIndexHtml: async () => new Response(index, { headers: { 'Content-Type': 'text/html' } }),
    findOpenLanguages: async () => ['en', 'ro', 'sv'],
    findHead: (address) => fetchPromptsHead(settings, address),
  });
}

describe('the first HTML of the writing prompts', () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.restoreAllMocks();
  });

  it('reads the page and its language from the address', () => {
    expect(parsePromptsAddress('/ro/prompts/poems/nature')).toEqual({
      place: { page: 'list', kind: 'poem', topic: 'nature' },
      language: 'ro',
    });
    expect(parsePromptsAddress('/prompts/poems/zebras')).toBeNull();
    expect(parsePromptsAddress('/prompts/earlier')).toBeNull();
  });

  it('writes the prompts, the links to each topic and the questions of the main page', async () => {
    const html = await (await answerFor('/prompts', mainPage)).text();
    expect(html).toContain('<h1>Writing prompts for stories, poems and plays</h1>');
    expect(html).toContain(
      'The quiet dragon: A dragon moves in at the end of the street &lt;b&gt;.',
    );
    expect(html).toContain('The prompt of this week: A man is done with sugar.');
    expect(html).toContain('<a href="/prompts/stories/fantasy">Fantasy writing prompts</a>');
    expect(html).toContain('<h3>Are the prompts free?</h3>');
    expect(html).toContain('hreflang="sv" href="https://site.example/sv/prompts"');
  });

  it('gives a topic its own title and names only the languages that have its prompts', async () => {
    const html = await (await answerFor('/ro/prompts/stories/fantasy', fantasyList)).text();
    expect(html).toContain(
      'rel="canonical" href="https://site.example/ro/prompts/stories/fantasy"',
    );
    expect(html).toContain('hreflang="en" href="https://site.example/prompts/stories/fantasy"');
    expect(html).not.toContain('hreflang="sv"');
    expect(html).toContain('href="/ro/prompts/stories/romance"');
    const english = await (await answerFor('/prompts/stories/fantasy', fantasyList)).text();
    expect(english).toContain('Fantasy writing prompts: 43 to try');
  });

  it('shows the link picture of its kind of prompt, in the page’s language (S1-E18-65)', async () => {
    const pictures = 'og:image" content="https://site.example/link-previews/pages/';
    const main = await (await answerFor('/prompts', mainPage)).text();
    expect(main).toContain(`${pictures}prompts-en-`);
    const topic = await (await answerFor('/ro/prompts/stories/fantasy', fantasyList)).text();
    expect(topic).toContain(`${pictures}storyPrompts-ro-`);
    const one = await (await answerFor('/prompts/the-quiet-dragon-2', onePrompt)).text();
    expect(one).toContain(`${pictures}prompts-en-`);
  });

  it('points a page without its own words to the English one', async () => {
    const html = await (await answerFor('/sv/prompts/the-quiet-dragon-2', onePrompt)).text();
    expect(html).toContain(
      'rel="canonical" href="https://site.example/prompts/the-quiet-dragon-2"',
    );
    expect(html).not.toContain('hreflang=');
  });

  it('writes one prompt with its stories and its words as the description', async () => {
    const answer = await answerFor('/prompts/the-quiet-dragon-2', onePrompt);
    const html = await answer.text();
    expect(html).toContain('>The quiet dragon: a writing prompt and its stories</title>');
    expect(html).toContain('<a href="/s/number-14">Number 14</a>');
    expect(answer.headers.get('X-Robots-Tag')).toBeNull();
  });

  it('keeps a prompt without a story out of search engines', async () => {
    const answer = await answerFor('/prompts/the-quiet-dragon-2', {
      ...onePrompt,
      stories: [],
      is_worth_listing: false,
    });
    expect(answer.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(await answer.text()).toContain('<meta name="robots" content="noindex">');
  });

  it('leads from an older name of a prompt to its address of today', async () => {
    const answer = await answerFor('/ro/prompts/the-loud-dragon-2?from=mail', onePrompt);
    expect(answer.status).toBe(301);
    expect(answer.headers.get('Location')).toBe('/ro/prompts/the-quiet-dragon-2?from=mail');
  });

  it('shows the weekly prompts at /prompts while the library is empty', async () => {
    const answer = await answerFor('/prompts', null);
    expect(answer.status).toBe(200);
    expect(await answer.text()).toContain('<h1>Stories from prompts</h1>');
  });

  it('always shows the weekly prompts at /prompts/earlier', async () => {
    const html = await (await answerFor('/prompts/earlier', null)).text();
    expect(html).toContain('<h1>Stories from prompts</h1>');
    expect(html).toContain('rel="canonical" href="https://site.example/prompts/earlier"');
  });

  it('leads from a topic without prompts to its kind, and answers 404 for anything else', async () => {
    const topic = await answerFor('/sv/prompts/poems/nature', null);
    expect(topic.status).toBe(302);
    expect(topic.headers.get('Location')).toBe('/sv/prompts/poems');
    expect((await answerFor('/prompts/poems', null)).status).toBe(404);
    expect((await answerFor('/prompts/the-quiet-dragon-2', null)).status).toBe(404);
    expect((await answerFor('/prompts/poems/zebras', null)).status).toBe(404);
  });

  it('lets the page load when the database can’t be reached, and keeps no copy of it', async () => {
    vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const answer = await answerFor('/prompts', new Error('no connection'));
    expect(answer.status).toBe(200);
    expect(answer.headers.get('Cache-Control')).toBe('no-store');
  });
});
