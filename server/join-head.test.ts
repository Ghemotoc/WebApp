/**
 * Tests for the joining pages' share pictures: the join card on "/sign-up" and the invitation
 * card, with noindex, on "/join/<code>" (bundle NEWLOOK-13b, board P05).
 */
import { describe, expect, it } from 'vitest';

import {
  handleJoinPage,
  joinHeadTags,
  parseJoinAddress,
  type JoinHeadHost,
  type JoinPage,
} from './join-head';
import type { LinkCard } from './link-preview';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A drawn card as the database would give it. */
const joinCard: LinkCard = {
  url: 'https://db.example.test/storage/v1/object/public/link-cards/join-ro.png',
  alt: 'Înscrie-te gratuit pe Example: povești de citit.',
};

/** A host that serves indexHtml and answers with the given card (or throws). */
function fakeHost(card: LinkCard | null | Error, asked?: JoinPage[]): JoinHeadHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml, { headers: { ETag: '"abc"' } }),
    findCard: async (page) => {
      asked?.push(page);
      if (card instanceof Error) throw card;
      return card;
    },
  };
}

describe('parseJoinAddress', () => {
  it('reads the sign-up page and an invite link, with or without a final slash', () => {
    expect(parseJoinAddress('/sign-up')).toBe('join');
    expect(parseJoinAddress('/sign-up/')).toBe('join');
    expect(parseJoinAddress('/join/AbC-12_x')).toBe('invite');
  });

  it('leaves other addresses and odd codes alone', () => {
    expect(parseJoinAddress('/join')).toBeNull();
    expect(parseJoinAddress('/join/a/b')).toBeNull();
    expect(parseJoinAddress('/join/%3Cscript%3E')).toBeNull();
    expect(parseJoinAddress('/sign-in')).toBeNull();
  });
});

describe('joinHeadTags', () => {
  it('gives the sign-up page the drawn card, shown large, with its alt text', () => {
    const tags = joinHeadTags('join', joinCard, 'Example');
    expect(tags).toContain(`<meta property="og:image" content="${joinCard.url}">`);
    expect(tags).toContain('<meta name="twitter:card" content="summary_large_image">');
    expect(tags).toContain('<meta property="og:site_name" content="Example">');
    expect(tags.join('')).not.toContain('noindex');
  });

  it('keeps an invite link out of search results, card or not', () => {
    expect(joinHeadTags('invite', null, 'Example')).toEqual([
      '<meta name="robots" content="noindex">',
    ]);
  });
});

describe('handleJoinPage', () => {
  it('writes the join card into the sign-up page', async () => {
    const asked: JoinPage[] = [];
    const response = await handleJoinPage(
      new Request('https://example.test/sign-up?utm_source=x'),
      fakeHost(joinCard, asked),
    );
    const html = await response.text();
    expect(asked).toEqual(['join']);
    expect(html).toContain(`og:image" content="${joinCard.url}"`);
    expect(response.headers.get('ETag')).toBeNull();
    expect(response.headers.get('X-Robots-Tag')).toBeNull();
  });

  it('marks an invite link noindex and asks for the invitation card', async () => {
    const asked: JoinPage[] = [];
    const response = await handleJoinPage(
      new Request('https://example.test/join/AbC123'),
      fakeHost(null, asked),
    );
    expect(asked).toEqual(['invite']);
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(await response.text()).toContain('<meta name="robots" content="noindex">');
  });

  it('still sends the page when the database can’t be reached', async () => {
    const response = await handleJoinPage(
      new Request('https://example.test/sign-up'),
      fakeHost(new Error('down')),
    );
    expect(response.status).toBe(200);
    expect(await response.text()).toBe(indexHtml);
  });

  it('leaves every other address alone', async () => {
    const response = await handleJoinPage(
      new Request('https://example.test/sign-in'),
      fakeHost(joinCard),
    );
    expect(response.headers.get('ETag')).toBe('"abc"');
  });
});
