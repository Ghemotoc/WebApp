/**
 * Unit tests for the link-cards worker (NEWLOOK-13b): the key check, drawing and keeping the due
 * cards, deleting withdrawn and unused files, and the cards whose letters the fonts lack. A fake
 * drawing and a fake fetch stand in for satori, the database and the Storage API.
 */
import { describe, expect, it } from 'vitest';

import { linkPreviewPalette } from '../../../server/link-preview-palette';

import { cardWordsByLanguage } from './card-words';
import type { StoryCardDetails } from './cards';
import {
  MAX_CARD_BYTES,
  handleLinkCards,
  isPng,
  isSameKey,
  withDrawableSigns,
  withProductName,
  type DueCard,
  type WorkerOptions,
} from './worker';

/** A call the fake fetch saw. */
interface SeenCall {
  url: string;
  method: string;
  body: unknown;
  /** How long the file may be cached; only an upload says it. */
  cacheTime?: string | null;
}

/** The first bytes of every PNG, then a little more. */
const pngBytes = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1, 2, 3]);

/** An Everyone story's details. */
function storyDetails(title = 'The Lantern Keeper'): StoryCardDetails {
  return {
    kind: 'story',
    language: 'en',
    title,
    writer: 'Mara Ilie',
    blurb: null,
    rating: 'all_ages',
    category_slug: 'fiction',
    genre: null,
    completion: 'completed',
    chapter_count: 2,
    year: null,
    cover: { kind: 'automatic', background: null, style: null },
  };
}

/** What the fake project answers. */
interface FakeAnswers {
  due: DueCard[];
  withdrawn?: string[];
  unused?: string[];
  uploadWorks?: boolean;
  claimWorks?: boolean;
  deletionWorks?: boolean;
}

/** What Storage answers to an upload, a deletion or the opening of a file; the other database calls get the same. */
function storageAnswer(method: string | undefined, answers: FakeAnswers): Response {
  const works = { POST: answers.uploadWorks, DELETE: answers.deletionWorks }[method ?? 'GET'] ?? true;
  return works ? Response.json([]) : new Response('no', { status: 500 });
}

/**
 * Worker options with a fake project and a fake drawing.
 *
 * @param answers - what the database and Storage answer
 * @param drawing - the bytes the fake drawing returns
 * @returns the options and the calls seen
 */
function fakeProject(answers: FakeAnswers, drawing: Uint8Array = pngBytes) {
  const calls: SeenCall[] = [];
  let nameNumber = 0;
  const fetchFunction = (async (url: string, init: RequestInit) => {
    const isJson = typeof init.body === 'string';
    calls.push({ url, method: init.method ?? 'GET', body: isJson ? JSON.parse(String(init.body)) : 'bytes', cacheTime: new Headers(init.headers).get('Cache-Control') });
    if (url.endsWith('/rpc/link_card_worker_claim')) {
      if (answers.claimWorks === false) return new Response('no', { status: 500 });
      return Response.json({ due: answers.due, withdrawn: answers.withdrawn ?? [] });
    }
    if (url.endsWith('/rpc/link_card_worker_save')) {
      const items = (JSON.parse(String(init.body)) as { items: unknown[] }).items;
      return Response.json({ saved: items.length, unused: answers.unused ?? [] });
    }
    return storageAnswer(init.method, answers);
  }) as typeof fetch;
  const options: WorkerOptions = {
    supabaseUrl: 'https://project.example',
    serviceRoleKey: 'service-key',
    workerKey: 'worker-key',
    brand: { name: 'Example', mark: 'data:,c', markOnDark: 'data:,d' },
    wordsByLanguage: cardWordsByLanguage,
    draw: async () => drawing,
    newName: () => `00000000-0000-4000-8000-00000000000${(nameNumber += 1)}`,
    fetchFunction,
  };
  return { options, calls };
}

/** A call from the database with the given key. */
function callWith(key: string, method = 'POST'): Request {
  return new Request('https://project.example/functions/v1/link-cards', {
    method,
    headers: { Authorization: `Bearer ${key}` },
  });
}

describe('handleLinkCards', () => {
  it('refuses anything but POST', async () => {
    const { options } = fakeProject({ due: [] });
    expect((await handleLinkCards(callWith('worker-key', 'GET'), options)).status).toBe(405);
  });

  it('answers "not set up" while the key or the brand is missing', async () => {
    const withoutKey = fakeProject({ due: [] }).options;
    expect((await handleLinkCards(callWith(''), { ...withoutKey, workerKey: undefined })).status).toBe(503);
    expect((await handleLinkCards(callWith('worker-key'), { ...withoutKey, brand: null })).status).toBe(503);
  });

  it('refuses a wrong key without asking the database anything', async () => {
    const { options, calls } = fakeProject({ due: [] });
    expect((await handleLinkCards(callWith('guess'), options)).status).toBe(401);
    expect(calls).toEqual([]);
  });

  it('draws each due card, uploads it under a new name and points the card at it', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const { options, calls } = fakeProject({ due: [due] });
    const answer = await handleLinkCards(callWith('worker-key'), options);
    expect(await answer.json()).toEqual({ drawn: 1, undrawable: 0, saved: 1, failed: 0, released: 0, withdrawn: 0 });
    const upload = calls.find((call) => call.url.includes('/storage/v1/object/link-cards/'));
    expect(upload?.url).toBe('https://project.example/storage/v1/object/link-cards/00000000-0000-4000-8000-000000000001.png');
    const save = calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'));
    expect(save?.body).toEqual({
      items: [
        {
          card_id: 'card-1',
          version: 'v1',
          file_path: '00000000-0000-4000-8000-000000000001.png',
          alt_text: 'The Lantern Keeper by Mara Ilie, a story on Example.',
        },
      ],
    });
  });

  it('answers 202 at once and draws afterwards when it can run work after the answer', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const { options, calls } = fakeProject({ due: [due] });
    const later: Promise<unknown>[] = [];
    const answer = await handleLinkCards(callWith('worker-key'), { ...options, runLater: (task) => later.push(task) });
    expect(answer.status).toBe(202);
    await Promise.all(later);
    expect(calls.some((call) => call.url.endsWith('/rpc/link_card_worker_save'))).toBe(true);
  });

  it('asks for the next batch only after a full one, so batches run one after another', async () => {
    const due = (id: string): DueCard => ({ card_id: id, version: 'v1', details: storyDetails() });
    let nextCalls = 0;
    const callNext = async () => {
      nextCalls += 1;
    };
    const full = fakeProject({ due: [due('card-1'), due('card-2')] });
    await handleLinkCards(callWith('worker-key'), { ...full.options, batchSize: 2, callNext });
    expect(nextCalls).toBe(1);
    const short = fakeProject({ due: [due('card-3')] });
    await handleLinkCards(callWith('worker-key'), { ...short.options, batchSize: 2, callNext });
    expect(nextCalls).toBe(1);
    const claim = short.calls.find((call) => call.url.endsWith('/rpc/link_card_worker_claim'));
    expect(claim?.body).toEqual({ batch_size: 2 });
  });

  it('deletes the files of withdrawn cards and the drawings the database did not take', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const { options, calls } = fakeProject({ due: [due], withdrawn: ['old.png'], unused: ['late.png'] });
    const answer = await handleLinkCards(callWith('worker-key'), options);
    expect((await answer.json()).withdrawn).toBe(1);
    const deletes = calls.filter((call) => call.method === 'DELETE').map((call) => call.body);
    expect(deletes).toEqual([{ prefixes: ['old.png'] }, { prefixes: ['late.png'] }]);
  });

  it('tells the database which files are gone, and only after a deletion that worked', async () => {
    for (const deletionWorks of [true, false]) {
      const { options, calls } = fakeProject({ due: [], withdrawn: ['old.png'], deletionWorks });
      expect((await handleLinkCards(callWith('worker-key'), options)).status).toBe(200);
      const told = calls.filter((call) => call.url.endsWith('/rpc/link_card_worker_files_deleted')).map((call) => call.body);
      expect(told).toEqual(deletionWorks ? [{ names: ['old.png'] }] : []);
    }
  });

  it('keeps a card whose letters the fonts lack without a picture, and draws nothing for it', async () => {
    const due: DueCard = { card_id: 'card-2', version: 'v2', details: storyDetails('ألف ليلة وليلة') };
    const { options, calls } = fakeProject({ due: [due] });
    const answer = await handleLinkCards(callWith('worker-key'), options);
    expect(await answer.json()).toEqual({ drawn: 0, undrawable: 1, saved: 1, failed: 0, released: 0, withdrawn: 0 });
    expect(calls.some((call) => call.url.includes('/storage/v1/object/link-cards/'))).toBe(false);
    const save = calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'));
    expect(save?.body).toEqual({ items: [{ card_id: 'card-2', version: 'v2', undrawable: true }] });
  });

  it('counts a drawing that is not a PNG, or too big, as failed, uploads nothing and lets the card go', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const notPng = fakeProject({ due: [due] }, new Uint8Array([1, 2, 3]));
    expect((await (await handleLinkCards(callWith('worker-key'), notPng.options)).json()).failed).toBe(1);
    const tooBig = new Uint8Array(MAX_CARD_BYTES + 1);
    tooBig.set(pngBytes);
    const big = fakeProject({ due: [due] }, tooBig);
    expect((await (await handleLinkCards(callWith('worker-key'), big.options)).json()).failed).toBe(1);
    expect(big.calls.some((call) => call.url.includes('/storage/v1/object/link-cards/'))).toBe(false);
    // LINKCARDS-V88: the failure is saved, so the database lets the claim go and counts it.
    const save = big.calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'));
    expect(save?.body).toEqual({ items: [{ card_id: 'card-1', version: 'v1', failed: true }] });
  });

  it('keeps going when one card’s drawing throws, and lets that card go (LINKCARDS-V88)', async () => {
    const first: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const second: DueCard = { card_id: 'card-2', version: 'v2', details: storyDetails('The Harbour') };
    const { options, calls } = fakeProject({ due: [first, second] });
    let drawings = 0;
    const draw = async () => {
      drawings += 1;
      if (drawings === 1) throw new Error('the words could not be placed');
      return pngBytes;
    };
    const errors: string[] = [];
    const originalError = console.error;
    console.error = (message: string) => errors.push(message);
    try {
      const answer = await handleLinkCards(callWith('worker-key'), { ...options, draw });
      expect(await answer.json()).toMatchObject({ drawn: 1, failed: 1, saved: 2 });
    } finally {
      console.error = originalError;
    }
    // The log names the card's kind, never its words or the error's message.
    expect(errors).toEqual(['link-cards: a story card could not be drawn: it threw a Error']);
    const save = calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'));
    const items = (save?.body as { items: { card_id: string }[] }).items;
    expect(items.map((item) => item.card_id).sort()).toEqual(['card-1', 'card-2']);
  });

  it('hands back the cards left once the drawing time is spent, and asks for the next batch', async () => {
    const due = (id: string): DueCard => ({ card_id: id, version: 'v1', details: storyDetails() });
    const { options, calls } = fakeProject({ due: [due('card-1'), due('card-2'), due('card-3')] });
    // A fake clock: every reading is 2,000 ms later than the one before, past the 1,200 ms budget.
    let clock = 0;
    const now = () => (clock += 2000);
    let nextCalls = 0;
    const callNext = async () => {
      nextCalls += 1;
    };
    const answer = await handleLinkCards(callWith('worker-key'), { ...options, batchSize: 4, now, callNext });
    expect(await answer.json()).toMatchObject({ drawn: 1, released: 2, failed: 0 });
    const save = calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'));
    expect((save?.body as { items: unknown[] }).items).toContainEqual({ card_id: 'card-3', version: 'v1', released: true });
    // The batch wasn't full, but cards were handed back, so the next call starts at once.
    expect(nextCalls).toBe(1);
  });

  it('counts a failed upload as failed', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const { options } = fakeProject({ due: [due], uploadWorks: false });
    expect((await (await handleLinkCards(callWith('worker-key'), options)).json()).failed).toBe(1);
  });

  it('answers 502 when the database can’t be reached', async () => {
    const { options } = fakeProject({ due: [], claimWorks: false });
    expect((await handleLinkCards(callWith('worker-key'), options)).status).toBe(502);
  });
});

describe('isSameKey and isPng', () => {
  it('matches only the exact key', () => {
    expect(isSameKey('worker-key', 'worker-key')).toBe(true);
    expect(isSameKey('worker-ke', 'worker-key')).toBe(false);
    expect(isSameKey('', 'worker-key')).toBe(false);
  });

  it('knows a PNG by its signature', () => {
    expect(isPng(pngBytes)).toBe(true);
    expect(isPng(new Uint8Array([0xff, 0xd8, 0xff]))).toBe(false);
  });
});

describe('withProductName', () => {
  it('fills the product name staff wrote as a placeholder, quotes and all', () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails('What {{productName}} can do') };
    const filled = withProductName(due, 'Example "Books"');
    expect(filled.details).toMatchObject({ title: 'What Example "Books" can do' });
    expect(filled.version).toBe('v1');
  });
});

describe('withDrawableSigns', () => {
  it('takes an invisible joiner out of a card’s words and keeps the rest of the card', () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails('1801.\u2060—A diary') };
    const ready = withDrawableSigns(due);
    expect(ready.details).toEqual(storyDetails('1801.—A diary'));
    expect(ready.version).toBe('v1');
  });
});

describe('a writer’s own cover (S1-E18-61)', () => {
  const picture = { address: 'data:image/png;base64,QQ==', colour: 'turquoise' as const };
  const dueWithCover = (failures = 0): DueCard => {
    const details = storyDetails();
    const cover = { ...details.cover, kind: 'upload', style: 'custom', background: 'pink', picture: 'a b/tall.webp' };
    return { card_id: 'card-1', version: 'v1', details: { ...details, cover }, failures };
  };

  /** Runs one card and gives every tree that was drawn, as text, and the addresses that were asked for. */
  async function drawnTrees(due: DueCard, readCover: WorkerOptions['readCover'], sizes: number[] = []) {
    const { options, calls } = fakeProject({ due: [due] });
    const trees: string[] = [];
    const draw: WorkerOptions['draw'] = async (tree) => {
      trees.push(JSON.stringify(tree));
      const file = new Uint8Array(sizes[trees.length - 1] ?? 20);
      file.set(pngBytes);
      return file;
    };
    await handleLinkCards(
      new Request('https://example.org', { method: 'POST', headers: { Authorization: 'Bearer worker-key' } }),
      { ...options, draw, readCover },
    );
    return { trees, opened: calls.filter((call) => call.method === 'GET').map((call) => call.url) };
  }

  it('opens the cover that the database names and draws it, with the card that goes with its color', async () => {
    const { trees, opened } = await drawnTrees(dueWithCover(), async () => picture);
    expect(opened).toEqual([expect.stringMatching(/\/storage\/v1\/object\/covers\/a%20b\/tall\.webp$/)]);
    expect(trees).toHaveLength(1);
    expect(trees[0]).toContain(picture.address);
    expect(trees[0]).toContain('"background":"#CA064B"');
  });

  it('lets apps keep a picture with a writer’s own cover for an hour, and any other for a year', async () => {
    const plain: DueCard = { card_id: 'card-2', version: 'v2', details: storyDetails() };
    for (const [due, cacheTime] of [[dueWithCover(), 'public, max-age=3600'], [plain, 'public, max-age=31536000, immutable']] as const) {
      const { options, calls } = fakeProject({ due: [due] });
      await handleLinkCards(callWith('worker-key'), { ...options, readCover: async () => picture });
      expect(calls.find((call) => call.body === 'bytes' && call.method === 'POST')?.cacheTime).toBe(cacheTime);
    }
  });

  it('opens nothing when the database names no cover', async () => {
    const due: DueCard = { card_id: 'card-1', version: 'v1', details: storyDetails() };
    const { opened } = await drawnTrees(due, async () => picture);
    expect(opened).toEqual([]);
  });

  it('draws the automatic cover when the picture can’t be read, or is no picture', async () => {
    const broken = await drawnTrees(dueWithCover(), () => Promise.reject(new Error('broken')));
    const unknown = await drawnTrees(dueWithCover(), async () => null);
    for (const { trees } of [broken, unknown]) {
      expect(trees).toHaveLength(1);
      expect(trees[0]).not.toContain(picture.address);
      expect(trees[0]).toContain(linkPreviewPalette.pink);
    }
  });

  it('draws the automatic cover when the card is over 600 KB, or failed twice before', async () => {
    const heavy = await drawnTrees(dueWithCover(), async () => picture, [MAX_CARD_BYTES + 1, 20]);
    expect(heavy.trees).toHaveLength(2);
    expect(heavy.trees[1]).not.toContain(picture.address);
    const again = await drawnTrees(dueWithCover(2), async () => picture);
    expect(again.opened).toEqual([]);
    expect(again.trees).toHaveLength(1);
    const second = await drawnTrees(dueWithCover(1), async () => picture);
    expect(second.trees[0]).toContain(picture.address);
  });

  it('gives a card with a writer’s own cover a call of its own', async () => {
    const plain: DueCard = { card_id: 'card-2', version: 'v2', details: storyDetails() };
    for (const due of [[dueWithCover(), plain], [plain, dueWithCover()]]) {
      const { options, calls } = fakeProject({ due });
      await handleLinkCards(callWith('worker-key'), { ...options, readCover: async () => picture });
      const saved = calls.find((call) => call.url.endsWith('/rpc/link_card_worker_save'))?.body;
      expect(JSON.stringify(saved)).toContain(`"card_id":"${due[1]?.card_id ?? ''}","version":"${due[1]?.version ?? ''}","released":true`);
    }
  });
});
