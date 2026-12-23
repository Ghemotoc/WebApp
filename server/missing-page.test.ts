/**
 * Tests for the answer of an address with no page (S1-E1-13): the 404 and the forward to a plain
 * address. src/app/plainPageStarts.test.ts checks the list of plain pages against the router.
 */
import { describe, expect, it } from 'vitest';

import { onRequestGet } from './localised-page-function';
import { missingPageAnswer, plainPageForward } from './missing-page';

const indexHtml = '<!doctype html><html lang="en"><head><title>Brand</title></head></html>';

/**
 * Opens an address the way Cloudflare does for every address under a language.
 *
 * @param path - the address after the site's name
 * @returns the function's answer
 */
function open(path: string): Promise<Response> {
  return onRequestGet({
    request: new Request(`https://example.test${path}`),
    env: {
      ASSETS: {
        fetch: () =>
          Promise.resolve(new Response(indexHtml, { headers: { 'Content-Type': 'text/html' } })),
      },
    },
  } as unknown as Parameters<typeof onRequestGet>[0]);
}

describe('plainPageForward', () => {
  it('gives the plain address of a page that has no address in that language', () => {
    expect(plainPageForward('/ro/classics')).toBe('/classics');
    expect(plainPageForward('/ro/legal/terms')).toBe('/legal/terms');
  });

  it('gives nothing for an unknown page or an address without a language', () => {
    expect(plainPageForward('/ro/nope')).toBeNull();
    expect(plainPageForward('/classics')).toBeNull();
    expect(plainPageForward('/ro')).toBeNull();
  });
});

describe('an address under a language with no page', () => {
  it('forwards to the plain address, with its query, when the page exists there', async () => {
    const response = await open('/ro/search?q=mare');
    expect(response.status).toBe(302);
    expect(response.headers.get('Location')).toBe('/search?q=mare');
  });

  it('answers 404 with noindex and still sends the app when there is no such page', async () => {
    const response = await open('/ro/nope');
    expect(response.status).toBe(404);
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    const html = await response.text();
    expect(html).toContain('<meta name="robots" content="noindex">');
    expect(html).toContain('<title>Brand</title>');
  });
});

describe('an address that spells out English (S1-E11-62)', () => {
  it('forwards for good to the plain address, with its query', async () => {
    const response = await open('/en/guides/start?ref=mail');
    expect(response.status).toBe(301);
    expect(response.headers.get('Location')).toBe('/guides/start?ref=mail');
  });
});

describe('missingPageAnswer', () => {
  it('keeps the headers it is given', () => {
    const answer = missingPageAnswer(indexHtml, new Headers({ 'X-Test': 'kept' }));
    expect(answer.status).toBe(404);
    expect(answer.headers.get('X-Test')).toBe('kept');
  });
});
