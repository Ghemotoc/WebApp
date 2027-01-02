/**
 * Tests for the joining and signing-in pages' heads: the join card on "/sign-up", the invitation
 * card, with noindex, on "/join/<code>", the site card on "/sign-in" and noindex on
 * "/staff/sign-in" (bundle NEWLOOK-13b, board P05), each with its own title and a description of
 * 140 characters or fewer, in English by default and in the inviter's language on an invite link
 * (bundle LINKCARDS-V88; Robert, 12 Dec 2026).
 */
import { describe, expect, it } from 'vitest';

import englishPageHeads from '../src/locales/en/pageHeads.json';
import romanianPageHeads from '../src/locales/ro/pageHeads.json';
import englishAuth from '../src/locales/en/auth.json';
import romanianAuth from '../src/locales/ro/auth.json';
import {
  handleJoinPage,
  joinHeadTags,
  joinPageWords,
  joinVisibleHtml,
  parseJoinAddress,
  type HeadLanguage,
  type JoinCardKind,
  type JoinHeadHost,
  type JoinPage,
} from './join-head';
import type { LinkCard } from './link-preview';

/** A small index.html like the one the build makes, with the product name as its title. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** A drawn card as the database would give it. */
const joinCard: LinkCard = {
  url: 'https://db.example.test/storage/v1/object/public/link-cards/join-en.png',
  alt: 'Read more. Write more. Talk about it.',
};

/** What a fake host was asked for. */
interface Asked {
  cards: string[];
  inviteCodes: string[];
}

/** A host that serves indexHtml, answers with the given card and invite language (or throws). */
function fakeHost(
  card: LinkCard | null | Error,
  asked: Asked = { cards: [], inviteCodes: [] },
  inviteLanguage: HeadLanguage | null | Error = null,
): JoinHeadHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml, { headers: { ETag: '"abc"' } }),
    findCard: async (kind: JoinCardKind, language: HeadLanguage) => {
      asked.cards.push(`${kind}:${language}`);
      if (card instanceof Error) throw card;
      return card;
    },
    findInviteLanguage: async (inviteCode: string) => {
      asked.inviteCodes.push(inviteCode);
      if (inviteLanguage instanceof Error) throw inviteLanguage;
      return inviteLanguage;
    },
  };
}

/** Reads one meta tag's content from a page. */
function metaContent(html: string, attribute: string, name: string): string | undefined {
  const pattern = new RegExp(`<meta ${attribute}="${name}" content="([^"]*)">`);
  return pattern.exec(html)?.[1];
}

describe('parseJoinAddress', () => {
  it('reads the four pages, with or without a final slash', () => {
    expect(parseJoinAddress('/sign-up')).toEqual({ page: 'join', inviteCode: null });
    expect(parseJoinAddress('/sign-up/')).toEqual({ page: 'join', inviteCode: null });
    expect(parseJoinAddress('/join/AbC-12_x')).toEqual({ page: 'invite', inviteCode: 'AbC-12_x' });
    expect(parseJoinAddress('/sign-in')).toEqual({ page: 'signIn', inviteCode: null });
    expect(parseJoinAddress('/staff/sign-in/')).toEqual({ page: 'staffSignIn', inviteCode: null });
  });

  it('leaves other addresses and odd codes alone', () => {
    expect(parseJoinAddress('/join')).toBeNull();
    expect(parseJoinAddress('/join/a/b')).toBeNull();
    expect(parseJoinAddress('/join/%3Cscript%3E')).toBeNull();
    expect(parseJoinAddress('/staff')).toBeNull();
    expect(parseJoinAddress('/log-in')).toBeNull();
  });
});

describe('the page words', () => {
  const pages: JoinPage[] = ['join', 'invite', 'signIn', 'staffSignIn'];
  const languages: HeadLanguage[] = ['en', 'ro'];
  // A product name twice as long as today's, so the limit holds after a rename (names are settings).
  const siteName = 'Example Stories';

  it('every page has a title and a description of 140 characters or fewer, in both languages', () => {
    for (const language of languages) {
      for (const page of pages) {
        const words = joinPageWords(page, language, siteName);
        expect(words.title.length).toBeGreaterThan(10);
        expect(words.description.length).toBeLessThanOrEqual(140);
        expect(words.title).not.toContain('{{');
        expect(words.description).not.toContain('{{');
      }
    }
  });

  it('uses the sign-up and invite descriptions Robert wrote (12 Dec 2026)', () => {
    expect(englishPageHeads.signUp.description).toBe(
      'Read more. Write more. Talk about it. Stories, poems and essays, one chapter at a time.',
    );
    expect(joinPageWords('invite', 'en', 'Brand').description).toBe(
      'A member invited you to Brand. Read more, write more, talk about it.',
    );
    expect(romanianPageHeads.signUp.description.startsWith('Citește mai mult.')).toBe(true);
  });

  it('never carries an offer or a plan', () => {
    const allWords = JSON.stringify([englishPageHeads, romanianPageHeads]);
    expect(allWords).not.toMatch(/\bPro\b|31|free|gratuit/i);
  });
});

describe('joinHeadTags', () => {
  const page = { siteName: 'Example', origin: 'https://example.test' };

  it('gives the sign-up page its words, the drawn card and a canonical link', () => {
    const tags = joinHeadTags({
      ...page,
      page: 'join',
      language: 'en',
      card: joinCard,
      pathname: '/sign-up',
    }).join('\n');
    const words = joinPageWords('join', 'en', 'Example');
    expect(metaContent(tags, 'name', 'description')).toBe(words.description);
    expect(metaContent(tags, 'property', 'og:title')).toBe(words.title);
    expect(metaContent(tags, 'property', 'og:description')).toBe(words.description);
    expect(metaContent(tags, 'name', 'twitter:title')).toBe(words.title);
    expect(metaContent(tags, 'name', 'twitter:description')).toBe(words.description);
    expect(metaContent(tags, 'property', 'og:image')).toBe(joinCard.url);
    expect(metaContent(tags, 'property', 'og:locale')).toBe('en_US');
    expect(tags).toContain('<link rel="canonical" href="https://example.test/sign-up">');
    expect(tags).not.toContain('noindex');
  });

  it('keeps an invite link out of search results, card or not', () => {
    const tags = joinHeadTags({
      ...page,
      page: 'invite',
      language: 'ro',
      card: null,
      pathname: '/join/AbC123',
    }).join('\n');
    expect(tags).toContain('<meta name="robots" content="noindex">');
    expect(tags).not.toContain('rel="canonical"');
    expect(metaContent(tags, 'property', 'og:url')).toBe('https://example.test/join/AbC123');
  });

  it('gives the log-in page the general picture while its card is not drawn', () => {
    const tags = joinHeadTags({
      ...page,
      page: 'signIn',
      language: 'en',
      card: null,
      pathname: '/sign-in',
    }).join('\n');
    expect(metaContent(tags, 'property', 'og:image')).toContain(
      'https://example.test/link-previews/pages/general-en-',
    );
  });

  it('gives the staff page no picture and keeps it out of search results', () => {
    const tags = joinHeadTags({
      ...page,
      page: 'staffSignIn',
      language: 'en',
      card: null,
      pathname: '/staff/sign-in',
    }).join('\n');
    expect(tags).not.toContain('og:image');
    expect(tags).toContain('<meta name="robots" content="noindex">');
  });
});

describe('handleJoinPage', () => {
  it('gives the sign-up and log-in pages the heading they show as the one h1 (H1-1)', async () => {
    const response = await handleJoinPage(
      new Request('https://example.test/sign-up'),
      fakeHost(null),
    );
    const html = await response.text();
    expect(html.match(/<h1[\s>]/g)).toHaveLength(1);
    const { title1, title2, title3 } = englishAuth.signUp.band;
    expect(html).toContain(`<h1>${title1} ${title2} ${title3}</h1>`);
    const signIn = romanianAuth.signIn.band;
    expect(joinVisibleHtml('signIn', 'ro')).toContain(`<h1>${signIn.title1} ${signIn.title2}</h1>`);
  });

  it('adds no words to an invite link or the staff log-in, which search engines skip (H1-1)', () => {
    expect(joinVisibleHtml('invite', 'en')).toBe('');
    expect(joinVisibleHtml('staffSignIn', 'en')).toBe('');
  });

  it('writes the title and the English join card into the sign-up page', async () => {
    const asked: Asked = { cards: [], inviteCodes: [] };
    const response = await handleJoinPage(
      new Request('https://example.test/sign-up?utm_source=x'),
      fakeHost(joinCard, asked),
    );
    const html = await response.text();
    expect(asked.cards).toEqual(['join:en']);
    expect(asked.inviteCodes).toEqual([]);
    expect(html).toContain(`og:image" content="${joinCard.url}"`);
    expect(html).toContain(
      `<title data-page-head data-site-name="Brand">${joinPageWords('join', 'en', 'Brand').title}</title>`,
    );
    expect(response.headers.get('ETag')).toBeNull();
    expect(response.headers.get('X-Robots-Tag')).toBeNull();
  });

  it('shows an invite link in the language of the member who made it', async () => {
    const asked: Asked = { cards: [], inviteCodes: [] };
    const response = await handleJoinPage(
      new Request('https://example.test/join/AbC123'),
      fakeHost(null, asked, 'ro'),
    );
    const html = await response.text();
    expect(asked.inviteCodes).toEqual(['AbC123']);
    expect(asked.cards).toEqual(['invite:ro']);
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
    expect(metaContent(html, 'property', 'og:description')).toBe(
      joinPageWords('invite', 'ro', 'Brand').description,
    );
  });

  it('shows an unknown invite, or one whose language cannot be read, in English', async () => {
    const unknown: Asked = { cards: [], inviteCodes: [] };
    await handleJoinPage(new Request('https://example.test/join/Nope'), fakeHost(null, unknown));
    expect(unknown.cards).toEqual(['invite:en']);
    const broken: Asked = { cards: [], inviteCodes: [] };
    await handleJoinPage(
      new Request('https://example.test/join/AbC123'),
      fakeHost(null, broken, new Error('down')),
    );
    expect(broken.cards).toEqual(['invite:en']);
  });

  it('asks for the site card on the log-in page and for no card on the staff page', async () => {
    const signIn: Asked = { cards: [], inviteCodes: [] };
    await handleJoinPage(new Request('https://example.test/sign-in'), fakeHost(null, signIn));
    expect(signIn.cards).toEqual(['home_page:en']);
    const staff: Asked = { cards: [], inviteCodes: [] };
    const response = await handleJoinPage(
      new Request('https://example.test/staff/sign-in'),
      fakeHost(joinCard, staff),
    );
    expect(staff.cards).toEqual([]);
    expect(response.headers.get('X-Robots-Tag')).toBe('noindex');
  });

  it('still sends the page, with its words, when the database can’t be reached', async () => {
    const response = await handleJoinPage(
      new Request('https://example.test/sign-up'),
      fakeHost(new Error('down')),
    );
    const html = await response.text();
    expect(response.status).toBe(200);
    expect(metaContent(html, 'property', 'og:image')).toContain('/pages/general-en-');
    expect(metaContent(html, 'name', 'description')).toBe(
      joinPageWords('join', 'en', 'Brand').description,
    );
  });

  it('leaves every other address alone', async () => {
    const response = await handleJoinPage(
      new Request('https://example.test/discover'),
      fakeHost(joinCard),
    );
    expect(response.headers.get('ETag')).toBe('"abc"');
    expect(await response.text()).toBe(indexHtml);
  });
});
