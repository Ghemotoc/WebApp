/**
 * The way back from the age check into the apps (story S1-E16-21). Who runs it: `npm test`. The
 * database is a fake fetch: these tests check where a check ends and what the page there says.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleAgeCheck } from '../age-check';

import { appAgeCheckAddress, appReturnPage } from './app-return';

const site = 'http://localhost';
const options = {
  supabaseUrl: 'http://db',
  anonKey: 'anon',
  secret: 'test-secret',
  settings: { mode: 'stub' },
};

/** Starts a check with [body] and gives the stand-in's page as text. */
async function standInPageAfterStart(body: string | null): Promise<string> {
  vi.stubGlobal(
    'fetch',
    vi.fn(async (address: string) =>
      address.endsWith('/rpc/my_age_check')
        ? Response.json({ outcome: 'ok', threshold: 13, can_start: true })
        : Response.json({ outcome: 'ok' }),
    ),
  );
  const start = new Request(`${site}/api/age-check/start`, {
    method: 'POST',
    headers: { Authorization: 'Bearer person-token' },
    body,
  });
  const { checkUrl } = (await (await handleAgeCheck(start, options)).json()) as {
    checkUrl: string;
  };
  return (await handleAgeCheck(new Request(checkUrl), options)).text();
}

/** The addresses behind the stand-in's links, in order: selfie, document, fail, cancel. */
function linksIn(page: string): string[] {
  return [...page.matchAll(/href="([^"]+)"/g)].map((link) =>
    String(link[1]).replaceAll('&amp;', '&'),
  );
}

afterEach(() => vi.unstubAllGlobals());

describe('where an age check ends', () => {
  it('goes back to the app when the app started it, finished or cancelled', async () => {
    const [selfie, , , cancel] = linksIn(await standInPageAfterStart('{"from":"app"}'));
    const finished = await handleAgeCheck(new Request(String(selfie)), options);
    expect(finished.headers.get('Location')).toBe(`${site}/age-check/app-return`);
    expect(cancel).toBe(`${site}/age-check/app-return?cancelled=1`);
  });

  it.each([
    ['no body', null],
    ['an empty object', '{}'],
    ['another word', '{"from":"App"}'],
    ['an address', '{"from":"https://elsewhere.example","returnUrl":"https://elsewhere.example"}'],
    ['a list', '["app"]'],
    ['text that isn’t JSON', 'from=app'],
  ])('goes back to the website with %s', async (_what, body) => {
    const links = linksIn(await standInPageAfterStart(body));
    const finished = await handleAgeCheck(new Request(String(links[0])), options);
    expect(finished.headers.get('Location')).toBe(`${site}/age-check/return`);
    expect(links[3]).toBe(`${site}/age-check/return?cancelled=1`);
    expect(links.every((link) => link.startsWith(`${site}/`))).toBe(true);
  });
});

describe('the page that opens the app again', () => {
  /** The page as a phone in [language] gets it, with [query] behind its address. */
  const pageIn = (language: string, query = '') =>
    appReturnPage(
      new Request(`${site}/age-check/app-return${query}`, {
        headers: { 'Accept-Language': language },
      }),
    );

  it('opens the app by itself and with a button', async () => {
    const html = await pageIn('en-US,en;q=0.9').text();
    expect(html).toContain(`content="0;url=${appAgeCheckAddress}"`);
    expect(html).toContain(`<a href="${appAgeCheckAddress}">Open the app</a>`);
  });

  it('speaks Romanian to a Romanian phone and English to any other', async () => {
    expect(await pageIn('ro-RO,ro;q=0.9').text()).toContain('<html lang="ro">');
    expect(await pageIn('de-DE').text()).toContain('<html lang="en">');
  });

  it('says the same whatever stands in its address, so it can never show a result', async () => {
    const plain = await pageIn('en').text();
    expect(await pageIn('en', '?cancelled=1&result=18_or_over').text()).toBe(plain);
  });

  it('is kept by no cache and shown by no search engine', () => {
    const { headers } = pageIn('en');
    expect(headers.get('Cache-Control')).toBe('no-store');
    expect(headers.get('X-Robots-Tag')).toBe('noindex');
  });
});
