/** Tests for the head of the named story lists (S1-E5-35). */
import { describe, expect, it } from 'vitest';

import { handleShelfList, parseShelfListAddress } from './shelf-list-head';

const index =
  '<html lang="en"><head><title>Site</title><meta property="og:site_name" content="Site" /></head>' +
  '<body><div id="root"></div></body></html>';

/** Asks for one address with English, Romanian and Swedish open. */
function answerFor(path: string): Promise<Response> {
  return handleShelfList(new Request(`https://site.example${path}`), {
    fetchIndexHtml: async () => new Response(index, { headers: { 'Content-Type': 'text/html' } }),
    findOpenLanguages: async () => ['en', 'ro', 'sv'],
  });
}

describe('the head of a named story list', () => {
  it('reads the list and the language from the address', () => {
    expect(parseShelfListAddress('/ro/discover/all/new/')).toEqual({ list: 'new', language: 'ro' });
    expect(parseShelfListAddress('/discover/c/poetry')).toBeNull();
  });

  it('says what the list is, with its canonical address and its other languages', async () => {
    const html = await (await answerFor('/discover/all/classics?utm_source=mail')).text();
    expect(html).toContain('Public-domain classics');
    expect(html).toContain(
      '<link rel="canonical" href="https://site.example/discover/all/classics"',
    );
    expect(html).toContain('href="https://site.example/ro/discover/all/classics"');
  });

  it('gives a later page its own canonical address and its number in the title', async () => {
    const html = await (await answerFor('/ro/discover/all/classics?page=3')).text();
    expect(html).toContain('href="https://site.example/ro/discover/all/classics?page=3"');
    expect(html).toContain('Pagina 3');
    expect(html).not.toContain('hreflang');
  });

  it('names the plain list for an address with a filter', async () => {
    const html = await (await answerFor('/discover/all/popular?genre=fantasy&page=3')).text();
    expect(html).toContain(
      '<link rel="canonical" href="https://site.example/discover/all/popular"',
    );
  });

  it("answers 404 for a list that doesn't exist and leaves a member's own list alone", async () => {
    expect((await answerFor('/discover/all/nothing')).status).toBe(404);
    expect(await (await answerFor('/discover/all/following')).text()).toBe(index);
  });

  it('leads a closed language to the plain page', async () => {
    const answer = await answerFor('/fr/discover/all/new');
    expect(answer.status).toBeGreaterThanOrEqual(300);
    expect(answer.headers.get('Location')).toContain('/discover/all/new');
  });
});
