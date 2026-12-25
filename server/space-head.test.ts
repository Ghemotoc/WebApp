/**
 * Tests for a space's search rule (GROWTH-4; Robert, 26 Nov 2026, 19:48 UTC: "Private spaces and
 * classes are not indexable and uncrawlable. But fully public spaces can be crawlable and
 * indexable").
 */
import { describe, expect, it } from 'vitest';

import { interfaceLanguages } from '../src/schemas/interfaceLanguages';

import {
  descriptionTags,
  handleSpacePage,
  parseSpaceAddress,
  parseThreadNumber,
  threadDescription,
  threadHeadingHtml,
  type SpaceHead,
  type SpaceHeadHost,
} from './space-head';

/** A small index.html like the one the build makes. */
const indexHtml =
  '<!doctype html><html lang="ro"><head><title>Brand</title></head><body><div id="root"></div></body></html>';

/** What the fake database answers: a yes or no alone, a whole head, or an error. */
type FakeAnswer = boolean | SpaceHead | Error;

/** A host that serves indexHtml and answers about the space (or throws). */
function fakeHost(answer: FakeAnswer, asked: string[] = []): SpaceHeadHost {
  return {
    fetchIndexHtml: async () => new Response(indexHtml, { headers: { ETag: '"abc"' } }),
    findOpenLanguages: async () => interfaceLanguages,
    findHead: async (spaceSlug, threadNumber) => {
      asked.push(threadNumber === null ? spaceSlug : `${spaceSlug}#${threadNumber}`);
      if (answer instanceof Error) throw answer;
      if (typeof answer === 'boolean')
        return { indexable: answer, card: null, description: null, thread: null };
      return answer;
    },
  };
}

/** Asks the handler for one address and reads the page and its robots header. */
async function open(path: string, answer: FakeAnswer, asked: string[] = []) {
  const response = await handleSpacePage(
    new Request(`https://example.test${path}`),
    fakeHost(answer, asked),
  );
  return { html: await response.text(), robots: response.headers.get('X-Robots-Tag') };
}

describe('parseSpaceAddress', () => {
  it('finds the space of its page, its tools and its threads', () => {
    expect(parseSpaceAddress('/spaces/cercul-fanteziei')).toBe('cercul-fanteziei');
    expect(parseSpaceAddress('/spaces/cercul-fanteziei/settings')).toBe('cercul-fanteziei');
    expect(parseSpaceAddress('/forums/space-cercul-fanteziei/12')).toBe('cercul-fanteziei');
  });

  it('leaves out the staff forums, the spaces list and "Start a space"', () => {
    expect(parseSpaceAddress('/forums/first-chapters/12')).toBeNull();
    expect(parseSpaceAddress('/forums')).toBeNull();
    expect(parseSpaceAddress('/spaces')).toBeNull();
    expect(parseSpaceAddress('/spaces/new')).toBeNull();
    expect(parseSpaceAddress('/spaces/<script>')).toBeNull();
  });
});

describe('parseThreadNumber', () => {
  it('reads a thread’s number from its address', () => {
    expect(parseThreadNumber('/forums/space-cercul/12')).toBe(12);
    expect(parseThreadNumber('/forums/space-cercul/12/')).toBe(12);
  });

  it('gives none for the space’s page, its forum, a new thread or a strange number', () => {
    expect(parseThreadNumber('/spaces/cercul')).toBeNull();
    expect(parseThreadNumber('/forums/space-cercul')).toBeNull();
    expect(parseThreadNumber('/forums/space-cercul/new')).toBeNull();
    expect(parseThreadNumber('/forums/space-cercul/012')).toBeNull();
  });
});

describe('handleSpacePage', () => {
  it('lets search engines list a fully public space and its threads', async () => {
    const asked: string[] = [];
    const page = await open('/forums/space-cercul/3', true, asked);
    expect(asked).toEqual(['cercul#3']);
    expect(page.html).not.toContain('noindex');
    expect(page.robots).toBeNull();
  });

  it('keeps a class, a private space or one for under-16s out of search engines', async () => {
    const page = await open('/spaces/clasa-a-noua', false);
    expect(page.html).toContain('<meta name="robots" content="noindex">');
    expect(page.robots).toBe('noindex');
  });

  it('keeps the space out when the database can’t be reached, as the safe side', async () => {
    const page = await open('/spaces/cercul', new Error('offline'));
    expect(page.html).toContain('<meta name="robots" content="noindex">');
    expect(page.robots).toBe('noindex');
  });

  it('sends a staff forum’s thread unchanged, without asking the database', async () => {
    const asked: string[] = [];
    const page = await open('/forums/first-chapters/12', false, asked);
    expect(asked).toEqual([]);
    expect(page.html).toBe(indexHtml);
    expect(page.robots).toBeNull();
  });

  it('adds the drawn card of a public thread as its link preview picture (NEWLOOK-13b, P04)', async () => {
    const card = {
      url: 'https://db.example.test/storage/v1/object/public/link-cards/t.png',
      alt: 'A thread in Cercul.',
    };
    const page = await open('/forums/space-cercul/3', {
      indexable: true,
      card,
      description: null,
      thread: null,
    });
    expect(page.html).toContain(`<meta property="og:image" content="${card.url}">`);
    expect(page.html).toContain('<meta property="og:image:alt" content="A thread in Cercul.">');
    expect(page.html).not.toContain('noindex');
    expect(page.robots).toBeNull();
  });

  it('gives a class the card that names nothing, and keeps it out of search engines (P07)', async () => {
    const card = {
      url: 'https://db.example.test/storage/v1/object/public/link-cards/class-ro.png',
      alt: 'A class.',
    };
    const page = await open('/spaces/clasa-a-noua', {
      indexable: false,
      card,
      description: null,
      thread: null,
    });
    expect(page.html).toContain('<meta name="robots" content="noindex">');
    expect(page.html).toContain('class-ro.png');
    expect(page.html).not.toContain('clasa-a-noua');
    expect(page.robots).toBe('noindex');
  });

  it('shows a class’s picture in the language the link asks for, else in English (S1-E18-36)', async () => {
    const picture = (language: string) => ({
      url: `https://db.example.test/class-${language}.png`,
      alt: 'A class.',
    });
    const head = {
      indexable: false,
      card: picture('en'),
      cards: { en: picture('en'), sv: picture('sv') },
      description: null,
      thread: null,
    };
    expect((await open('/spaces/clasa-a-noua?lang=sv', head)).html).toContain('class-sv.png');
    expect((await open('/spaces/clasa-a-noua?lang=de', head)).html).toContain('class-en.png');
    expect((await open('/spaces/clasa-a-noua', head)).html).toContain('class-en.png');
  });

  it('puts a public space’s description in its page head, since its card no longer draws it (Version 97)', async () => {
    const description = 'For people who write fantasy: magic systems, invented worlds & folklore.';
    const page = await open('/spaces/cercul', {
      indexable: true,
      card: null,
      description,
      thread: null,
    });
    const line = 'For people who write fantasy: magic systems, invented worlds &amp; folklore.';
    expect(page.html).toContain(`<meta property="og:description" content="${line}">`);
    expect(page.html).toContain(`<meta name="twitter:description" content="${line}">`);
    expect(page.html).toContain(`<meta name="description" content="${line}">`);
    expect(page.html).not.toContain('noindex');
  });

  it('never puts a description on a space search engines may not list', async () => {
    const page = await open('/spaces/young-poets', {
      indexable: false,
      card: null,
      description: 'Poems.',
      thread: null,
    });
    expect(page.html).not.toContain('og:description');
    expect(page.robots).toBe('noindex');
  });

  it('gives a public thread’s page its title, its space and Join the talk, never a post (P04)', async () => {
    const thread = {
      title: 'Which town would you set a winter story in?',
      spaceName: 'Set in Romania',
      language: 'en' as const,
    };
    const page = await open('/forums/space-set-in-romania/4', {
      indexable: true,
      card: null,
      description: null,
      thread,
    });
    expect(page.html).toContain(
      '<meta property="og:description" content="Which town would you set a winter story in? Join the talk in Set in Romania on Brand.">',
    );
  });

  it('gives a public thread its title as the one h1, and a private one none (H1-1)', async () => {
    const thread = {
      title: 'Winter <towns>',
      spaceName: 'Set in Romania',
      language: 'en' as const,
    };
    const head = { indexable: true, card: null, description: null, thread };
    const page = await open('/forums/space-set-in-romania/4', head);
    expect(page.html).toContain('<main lang="en"><h1>Winter &lt;towns&gt;</h1></main>');
    expect(threadHeadingHtml({ ...head, indexable: false })).toBe('');
    expect(threadHeadingHtml({ ...head, thread: null })).toBe('');
  });

  it('closes a thread title without a mark, and words it in Romanian for a Romanian space', () => {
    const thread = { title: 'Orașe de iarnă', spaceName: 'Cercul', language: 'ro' as const };
    expect(threadDescription(thread, 'Brand')).toBe(
      'Orașe de iarnă. Intră în discuție în Cercul pe Brand.',
    );
  });

  it('shortens a long description to whole words', () => {
    const [tag] = descriptionTags(`${'word '.repeat(60)}end`);
    expect(tag).toMatch(/word…">$/);
    expect(descriptionTags('   ')).toEqual([]);
  });
});
