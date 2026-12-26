/**
 * Tests for the lists kept for crawlers (S1-E5-35): when the database is spared a read, when it is
 * asked anyway, and that a busy crawler never costs a person the first page's answers.
 */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { startDataFor } from './start-data';
import { resetReadsAheadForTests } from './start-data-gate';

const host = {
  supabaseUrl: 'https://database.example',
  anonKey: 'public',
  cloudflareCountry: 'RO',
  signingSecret: 'test-secret',
};

const robot = { 'User-Agent': 'Mozilla/5.0 (compatible; Googlebot/2.1)' };
const person = { 'User-Agent': 'Mozilla/5.0 Safari/605.1.15', 'Sec-Fetch-Dest': 'document' };

/** What Cloudflare's cache holds in a test: each answer by its address. */
let kept: Map<string, Response>;
/** The database: one story in every list, unless a test says otherwise. */
let database: ReturnType<typeof vi.fn<typeof fetch>>;

/** Opens a page and waits until it is whole. */
async function open(path: string, headers: Record<string, string>, country = 'RO') {
  const request = new Request(`https://site.example${path}`, { headers });
  const built = new Response('<html><body></body></html>', {
    headers: { 'Content-Type': 'text/html' },
  });
  const run = startDataFor(request, { ...host, cloudflareCountry: country });
  return (await run.intoPage(Promise.resolve(built))).text();
}

/** How often the database was asked for a list of stories. */
function listReads(): number {
  return database.mock.calls.filter(([address]) => String(address).endsWith('browse_stories'))
    .length;
}

/** How long each kept list stays, in the order they were kept. */
function keptFor(): (string | null)[] {
  return [...kept.values()].map((answer) => answer.headers.get('Cache-Control'));
}

beforeEach(() => {
  kept = new Map();
  database = vi.fn<typeof fetch>(async () =>
    Response.json({ total: 1, stories: [{ slug: 'the-kite', title: 'The Kite' }] }),
  );
  vi.stubGlobal('fetch', database);
  vi.stubGlobal('caches', {
    default: {
      match: async (address: string) => kept.get(address)?.clone(),
      put: async (address: string, answer: Response) => void kept.set(address, answer),
    },
  });
});

afterEach(() => {
  vi.unstubAllGlobals();
  vi.useRealTimers();
  resetReadsAheadForTests();
});

describe('the lists kept for crawlers', () => {
  it('spare the database a second robot on the same page', async () => {
    await open('/de/discover/all/classics?page=3', robot);
    const german = await open('/de/discover/all/classics?page=3', robot);

    expect(listReads()).toBe(1);
    // The place on our own address lets Cloudflare empty the kept lists by prefix.
    expect([...kept.keys()][0]).toMatch(
      /^https:\/\/site\.example\/crawler-lists\/1\/RO\/browse_stories\?asked=/,
    );
    expect(german).toContain('<a href="/s/the-kite">The Kite</a>');
    // Another part of the list is another question.
    await open('/discover/all/classics?page=4', robot);
    expect(listReads()).toBe(2);
  });

  it('are kept for each language, because the classics start with the page’s own (S1-E5-39)', async () => {
    await open('/discover/all/classics', robot);
    await open('/de/discover/all/classics', robot);
    expect(listReads()).toBe(2);
    const questions = database.mock.calls.map(([, options]) => String(options?.body));
    expect(questions.filter((body) => body.includes('"languages_first":"de"'))).toHaveLength(1);
  });

  it('are asked again for another country, whose hidden books differ', async () => {
    await open('/discover/all/classics', robot);
    await open('/discover/all/classics', robot, 'GB');
    expect(listReads()).toBe(2);
  });

  it('stay a day for the classics and half an hour for any other list', async () => {
    await open('/discover/all/classics', robot);
    await open('/discover/g/sonnets', robot);
    expect(keptFor()).toEqual(['public, max-age=86400', 'public, max-age=1800']);
  });

  it('never reach a person, and a person leaves none behind', async () => {
    await open('/discover/all/classics', person);
    expect(kept.size).toBe(0);
    await open('/discover/all/classics', robot);
    await open('/discover/all/classics', person);
    expect(listReads()).toBe(3);
  });

  it.each([
    ['an error', () => Response.json({ message: 'no' }, { status: 500 })],
    ['an empty list', () => Response.json({ total: 0, stories: [] })],
  ])('hold no copy of %s', async (_what, answer) => {
    database.mockImplementation(async () => answer());
    await open('/discover/all/classics', robot);
    expect(kept.size).toBe(0);
  });

  it("keep a book's facts for the pages of its chapters, a member's story for half an hour", async () => {
    const book = (author: object | null) => ({
      slug: 'the-kite',
      title: 'The Kite',
      writer: { handle: 'wren', display_name: 'Wren', classic_author: author },
    });
    database.mockImplementation(async (address) =>
      Response.json(String(address).endsWith('get_story_page') ? book({ slug: 'ada' }) : null),
    );
    await open('/s/the-kite/aaaaaaaa', robot);
    await open('/s/the-kite/bbbbbbbb', robot);
    expect(database).toHaveBeenCalledTimes(1);
    expect(keptFor()).toEqual(['public, max-age=86400']);

    kept.clear();
    database.mockImplementation(async (address) =>
      Response.json(String(address).endsWith('get_story_page') ? book(null) : null),
    );
    await open('/s/the-kite/aaaaaaaa', robot);
    expect(keptFor()).toEqual(['public, max-age=1800']);
  });

  it("keep a story and its writer's works apart, although both are asked by the same name", async () => {
    await open('/s/the-kite', robot);
    const functions = [...kept.keys()].map((address) => new URL(address).pathname);
    expect(functions).toEqual([
      '/crawler-lists/1/RO/get_story_page',
      '/crawler-lists/1/RO/more_by_writer',
    ]);
  });

  it('are read from the database when the cache fails', async () => {
    const broken = async () => Promise.reject(new Error('no cache'));
    vi.stubGlobal('caches', { default: { match: broken, put: broken } });
    expect(await open('/discover/all/classics', robot)).toContain('/s/the-kite');
  });
});

describe('a database that is late for a robot', () => {
  it("stops the robots' reads for a minute, and no person's", async () => {
    vi.useFakeTimers({ toFake: ['Date'] });
    // The answer comes, but the clock says it took four seconds.
    database.mockImplementationOnce(async () => {
      vi.setSystemTime(Date.now() + 4000);
      return Response.json({ total: 1, stories: [{ slug: 'the-kite', title: 'The Kite' }] });
    });
    expect(await open('/discover/all/classics', robot)).toContain('/s/the-kite');

    await open('/discover/all/classics?page=2', robot);
    expect(listReads()).toBe(1);
    expect(await open('/discover/all/classics?page=2', person)).toContain('id="start-data"');
    expect(listReads()).toBe(2);
    // After the minute robots get their links again.
    vi.setSystemTime(Date.now() + 60_000);
    await open('/discover/all/classics?page=2', robot);
    expect(listReads()).toBe(3);
  });
});
