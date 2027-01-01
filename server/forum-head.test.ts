/**
 * Tests for a staff forum's search and share words (S1-E18-40): its own name and line in the link's
 * language, a thread's title, and nothing at all for what a visitor may not open.
 * Who runs it: `npm test`. What it calls: server/forum-head.ts with made-up forums.
 */
import { describe, expect, it, vi } from 'vitest';

import { interfaceLanguages } from '../src/schemas/interfaceLanguages';
import {
  fetchForumHead,
  handleForumPage,
  parseForumAddress,
  type ForumHead,
  type ForumHeadHost,
} from './forum-head';

/** The app's page, with a made-up product name. */
const indexHtml =
  '<!doctype html><html lang="en"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A made-up forum. */
const swap: ForumHead = {
  name: 'Byt feedback',
  description: 'Byt kapitel och ge varandra ärlig feedback',
  threadTitle: null,
  card: { url: 'https://db.example/card.png', alt: 'Brand' },
};

/** Opens an address and returns its HTML. */
async function open(path: string, findHead: ForumHeadHost['findHead']): Promise<string> {
  const response = await handleForumPage(new Request(`https://example.com${path}`), {
    fetchIndexHtml: async () => new Response(indexHtml),
    findOpenLanguages: async () => interfaceLanguages,
    findHead,
  });
  return response.text();
}

describe('parseForumAddress', () => {
  it('reads a forum and a thread in it', () => {
    expect(parseForumAddress('/forums/feedback-swap/')).toEqual({
      forumSlug: 'feedback-swap',
      threadNumber: null,
    });
    expect(parseForumAddress('/forums/feedback-swap/12')?.threadNumber).toBe(12);
  });

  it('leaves the list, the search, a new thread and a space’s forum alone', () => {
    const others = [
      '',
      '/new',
      '/search',
      '/feedback-swap/new',
      '/space-circle',
      '/space-circle/3',
    ];
    for (const path of others) expect(parseForumAddress(`/forums${path}`)).toBeNull();
  });
});

describe('handleForumPage', () => {
  it('shows a forum’s name, line and picture in the language of the link', async () => {
    const findHead = vi.fn(async () => swap);
    const html = await open('/forums/feedback-swap?lang=sv', findHead);
    expect(findHead).toHaveBeenCalledWith({ forumSlug: 'feedback-swap', threadNumber: null }, 'sv');
    expect(html).toContain('<meta property="og:title" content="Byt feedback">');
    expect(html).toContain(`<meta property="og:description" content="${swap.description}">`);
    expect(html).toContain('<meta property="og:image" content="https://db.example/card.png">');
    expect(html).toContain('<h1>Byt feedback</h1>');
    expect(html).toContain('<html lang="sv">');
    // The shared address keeps the language; search engines list the plain one.
    expect(html).toContain('og:url" content="https://example.com/forums/feedback-swap?lang=sv"');
    expect(html).toContain('rel="canonical" href="https://example.com/forums/feedback-swap"');
  });

  it('takes the line of the list of forums when a forum has none', async () => {
    const html = await open('/forums/long-reads', async () => ({ ...swap, description: '' }));
    expect(html).toMatch(/og:description" content="Writing forums for questions/);
  });

  it('shows a thread’s title and its forum, and escapes both', async () => {
    const head = { ...swap, name: 'Book talk', threadTitle: 'Is <Emma> funny?' };
    const html = await open('/forums/book-talk/7', async () => head);
    expect(html).toContain('og:title" content="Is &lt;Emma&gt; funny?"');
    expect(html).toContain('Is &lt;Emma&gt; funny? Join the talk in Book talk on Brand.');
    expect(html).toContain('rel="canonical" href="https://example.com/forums/book-talk/7"');
  });

  it('says nothing about an address a visitor may not open, or without the database', async () => {
    expect(await open('/forums/book-talk/7', async () => null)).toBe(indexHtml);
    const offline = () => Promise.reject(new Error('offline'));
    expect(await open('/forums/book-talk', offline)).toBe(indexHtml);
  });
});

describe('fetchForumHead', () => {
  /** A database that knows one forum and answers a thread's read with the given thread. */
  const settingsWith = (thread: unknown) => ({
    supabaseUrl: 'https://db.example',
    anonKey: 'public',
    fetch: async (address: string | URL | Request) => {
      const name = String(address).split('/').at(-1);
      const answers: Record<string, unknown> = {
        forum_index: [{ slug: 'book-talk', name: 'Book talk', description: null }],
        forum_thread: thread,
        website_link_card: null,
      };
      return Response.json(answers[name ?? '']);
    },
  });
  const read = (thread: unknown, forumSlug = 'book-talk', threadNumber: number | null = 7) =>
    fetchForumHead(settingsWith(thread), { forumSlug, threadNumber }, 'en');

  it('reads the thread of this forum', async () => {
    const head = await read({ thread: { title: 'Emma', forum_slug: 'book-talk' } });
    expect(head).toEqual({ name: 'Book talk', description: '', threadTitle: 'Emma', card: null });
  });

  it('gives nothing for a hidden thread, another forum’s thread or an unknown forum', async () => {
    expect(await read(null)).toBeNull();
    expect(await read({ thread: { title: 'Emma', forum_slug: 'contests' } })).toBeNull();
    expect(await read(null, 'nope', null)).toBeNull();
  });
});
