/**
 * Unit tests for meaning-based search (SEARCH-2d): the query vector the search page asks for, and
 * the worker that renews stale story vectors. Workers AI and Supabase are faked; nothing leaves
 * the machine.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
  handleEmbedStories,
  handleMeaningQuery,
  meaningSize,
  vectorsOf,
  type EmbedStoriesOptions,
  type MeaningAi,
} from './meaning-search';

/** A vector of the right size, every number the same. */
function vectorOf(value: number): number[] {
  return Array.from({ length: meaningSize }, () => value);
}

/** A fake model that answers one vector a text, the first number being the text's length. */
function fakeAi(): MeaningAi & { calls: string[][] } {
  const calls: string[][] = [];
  return {
    calls,
    run: (_model, input) => {
      calls.push(input.text);
      return Promise.resolve({ data: input.text.map((text) => vectorOf(text.length)) });
    },
  };
}

/** The search page's call. */
function queryCall(words: string, method = 'GET'): Request {
  return new Request(`https://site.test/api/search?q=${encodeURIComponent(words)}`, { method });
}

describe('vectorsOf', () => {
  it('refuses an answer with the wrong number of vectors', async () => {
    const ai: MeaningAi = { run: () => Promise.resolve({ data: [vectorOf(1)] }) };
    await expect(vectorsOf(ai, ['one', 'two'])).rejects.toThrow('Unexpected vectors');
  });

  it('refuses a vector of the wrong size', async () => {
    const ai: MeaningAi = { run: () => Promise.resolve({ data: [[1, 2, 3]] }) };
    await expect(vectorsOf(ai, ['one'])).rejects.toThrow('Unexpected vectors');
  });
});

describe('handleMeaningQuery', () => {
  it('answers the vector of what the reader typed, kept by no cache', async () => {
    const ai = fakeAi();
    const response = await handleMeaningQuery(queryCall('  a lighthouse keeper  '), ai);
    expect(response.status).toBe(200);
    expect(response.headers.get('Cache-Control')).toBe('no-store');
    const body = (await response.json()) as { meaning: number[] };
    expect(body.meaning).toHaveLength(meaningSize);
    // The words are trimmed before they reach the model.
    expect(ai.calls).toEqual([['a lighthouse keeper']]);
  });

  it('answers 204 when Workers AI is not set up, so the page searches by words', async () => {
    const response = await handleMeaningQuery(queryCall('keeper'), undefined);
    expect(response.status).toBe(204);
  });

  it('answers 204 when the model fails', async () => {
    const ai: MeaningAi = { run: () => Promise.reject(new Error('down')) };
    const response = await handleMeaningQuery(queryCall('keeper'), ai);
    expect(response.status).toBe(204);
  });

  it('answers 204 when the model is slower than 300 ms', async () => {
    vi.useFakeTimers();
    const ai: MeaningAi = { run: () => new Promise(() => undefined) };
    const answer = handleMeaningQuery(queryCall('keeper'), ai);
    await vi.advanceTimersByTimeAsync(301);
    expect((await answer).status).toBe(204);
    vi.useRealTimers();
  });

  it('refuses an empty or too long query, and anything but GET', async () => {
    const ai = fakeAi();
    expect((await handleMeaningQuery(queryCall('   '), ai)).status).toBe(400);
    expect((await handleMeaningQuery(queryCall('x'.repeat(201)), ai)).status).toBe(400);
    expect((await handleMeaningQuery(queryCall('keeper', 'POST'), ai)).status).toBe(405);
    expect(ai.calls).toEqual([]);
  });
});

/** The database's call, with the given key. */
function workerCall(key: string): Request {
  return new Request('https://site.test/api/embed-stories', {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}` },
  });
}

/**
 * Fakes Supabase: the claim answers two stories, the save answers how many it got.
 *
 * @returns every call made, with its function name and body
 */
function fakeDatabase(claimed: unknown[] = twoStories) {
  const calls: { name: string; body: Record<string, unknown> }[] = [];
  vi.stubGlobal('fetch', (url: string, init: RequestInit) => {
    const name = url.split('/rpc/')[1] ?? '';
    const body = JSON.parse(String(init.body)) as Record<string, unknown>;
    calls.push({ name, body });
    if (name === 'meaning_worker_claim') return Promise.resolve(Response.json(claimed));
    const items = body.items as unknown[];
    return Promise.resolve(Response.json(items.length));
  });
  return calls;
}

const twoStories = [
  { story_id: 'story-1', text: 'The Keeper.', version: 'v1' },
  { story_id: 'story-2', text: 'Salt Nights. A sea story.', version: 'v2' },
];

describe('handleEmbedStories', () => {
  afterEach(() => vi.unstubAllGlobals());

  const optionsWith = (ai: MeaningAi | undefined): EmbedStoriesOptions => ({
    supabaseUrl: 'https://db.test',
    anonKey: 'anon',
    workerKey: 'worker-key',
    ai,
  });

  it('claims stale stories, embeds them in one call and saves each with its version', async () => {
    const calls = fakeDatabase();
    const ai = fakeAi();
    const response = await handleEmbedStories(workerCall('worker-key'), optionsWith(ai));
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({ saved: 2 });
    expect(ai.calls).toEqual([['The Keeper.', 'Salt Nights. A sea story.']]);
    const save = calls.find((call) => call.name === 'meaning_worker_save');
    const items = save?.body.items as { story_id: string; version: string; meaning: number[] }[];
    expect(items.map((item) => [item.story_id, item.version, item.meaning[0]])).toEqual([
      ['story-1', 'v1', 'The Keeper.'.length],
      ['story-2', 'v2', 'Salt Nights. A sea story.'.length],
    ]);
  });

  it('refuses a call without the worker key', async () => {
    const calls = fakeDatabase();
    const response = await handleEmbedStories(workerCall('wrong'), optionsWith(fakeAi()));
    expect(response.status).toBe(401);
    expect(calls).toEqual([]);
  });

  it('says it is not set up without the key or the binding', async () => {
    fakeDatabase();
    const noBinding = await handleEmbedStories(workerCall('worker-key'), optionsWith(undefined));
    expect(noBinding.status).toBe(503);
    const noKey = await handleEmbedStories(workerCall(''), {
      ...optionsWith(fakeAi()),
      workerKey: undefined,
    });
    expect(noKey.status).toBe(503);
  });

  it('saves nothing when the model fails, so the stories stay stale for the next run', async () => {
    const calls = fakeDatabase();
    const ai: MeaningAi = { run: () => Promise.reject(new Error('down')) };
    const response = await handleEmbedStories(workerCall('worker-key'), optionsWith(ai));
    expect(response.status).toBe(503);
    expect(calls.map((call) => call.name)).toEqual(['meaning_worker_claim']);
  });

  it('does not call the model when nothing is stale', async () => {
    fakeDatabase([]);
    const ai = fakeAi();
    const response = await handleEmbedStories(workerCall('worker-key'), optionsWith(ai));
    expect(await response.json()).toEqual({ saved: 0 });
    expect(ai.calls).toEqual([]);
  });
});
