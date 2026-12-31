/**
 * Tests for /llms.txt, the map of the site for AI tools (bundle GEO-1).
 */
import { describe, expect, it } from 'vitest';

import {
  buildLlmsTxt,
  guideLinksOf,
  handleLlmsTxt,
  helpLinksOf,
  questionsOf,
  withTokensFilled,
  type LlmsHost,
  type LlmsInput,
} from './llms-txt';

/** A small site: one landing page, one guide, one help page and one question. */
const input: LlmsInput = {
  siteName: 'SiteName',
  summary: 'Read and write stories, poems and free classics.',
  classicsCount: 4475,
  openLanguages: ['en', 'ro'],
  landingPages: [{ title: 'Write', path: '/c/write', line: 'Post one chapter at a time.' }],
  guides: [{ title: 'Point of view', path: '/guides/craft/point-of-view', line: 'Whose eyes?' }],
  helpPages: [{ title: 'Your account', path: '/help/account', line: '' }],
  questions: [{ question: 'Is it free?', answer: 'Yes, joining is free.' }],
};

describe('buildLlmsTxt', () => {
  const text = buildLlmsTxt(input, 'https://example.test');

  it('opens with the site’s name and the home page’s description as a quote (llmstxt.org)', () => {
    expect(
      text.startsWith('# SiteName\n\n> Read and write stories, poems and free classics.\n'),
    ).toBe(true);
  });

  it('names the open languages (S1-E18-01)', () => {
    expect(text).toContain('The interface is in English and Romanian.');
    const withSwedish = buildLlmsTxt(
      { ...input, openLanguages: ['en', 'ro', 'sv'] },
      'https://a.test',
    );
    expect(withSwedish).toContain('The interface is in English, Romanian and Swedish.');
  });

  it('states the facts, with the classics’ number in English format', () => {
    expect(text).toContain('- 4,475 public-domain classics are free to read in full');
    expect(text).toContain('one chapter at a time');
  });

  it('lists the main pages, landing pages, guides and help on the request’s own origin', () => {
    expect(text).toContain('## Main pages');
    expect(text).toContain('- [Discover](https://example.test/discover): ');
    expect(text).toContain('- [Write](https://example.test/c/write): Post one chapter at a time.');
    expect(text).toContain('(https://example.test/guides/craft/point-of-view): Whose eyes?');
    expect(text).toContain('- [Your account](https://example.test/help/account)\n');
  });

  it('gives each question its answer, as the home page shows them', () => {
    expect(text).toContain('### Is it free?\n\nYes, joining is free.');
  });

  it('says how AI tools may use the site: no writers’ chapters, classics open to search and AI assistants', () => {
    expect(text).toContain('## Use by AI tools');
    expect(text).toContain(
      "The text of members' stories (their chapters) is never given to AI tools",
    );
    expect(text).toContain(
      'Public-domain classics, every chapter included, are open to search engines, AI assistants and AI search. Crawlers that only collect text to train AI may read what /robots.txt opens to them.',
    );
  });

  it('leaves out an empty list and the classics line when the number is unknown', () => {
    const bare = buildLlmsTxt(
      { ...input, classicsCount: null, guides: [], helpPages: [], questions: [], landingPages: [] },
      'https://example.test',
    );
    expect(bare).not.toContain('## Writing guides\n\n-');
    expect(bare).not.toContain('## Questions');
    expect(bare).not.toContain('public-domain classics are free');
    expect(bare.endsWith('\n')).toBe(true);
    expect(bare.endsWith('\n\n')).toBe(false);
  });

  it('falls back to the platform’s own line when the home page has no description', () => {
    expect(buildLlmsTxt({ ...input, summary: '' }, 'https://example.test')).toContain(
      '> Post stories, poems and essays one chapter at a time',
    );
  });
});

describe('withTokensFilled', () => {
  it('fills the site’s name and the classics’ number and drops any other token', () => {
    expect(withTokensFilled('{{productName}} has {{classicsCount}} classics', input)).toBe(
      'SiteName has 4,475 classics',
    );
    expect(
      withTokensFilled('{{classicsCount}} classics {{unknown}}', { ...input, classicsCount: null }),
    ).toBe('classics');
  });
});

describe('the database rows', () => {
  it('leaves out a help page or guide staff hid from search engines', () => {
    const help = helpLinksOf([
      { entry_key: 'account', content: { title: 'Your account', body: 'How to sign in.' } },
      { entry_key: 'hidden', content: { title: 'Hidden', body: 'x', search: { hidden: true } } },
    ]);
    expect(help).toEqual([
      { title: 'Your account', path: '/help/account', line: 'How to sign in.' },
    ]);
    const guides = guideLinksOf([
      {
        entry_key: 'pov',
        content: { title: 'Point of view', summary: 'Whose eyes?', area: 'craft' },
      },
      { entry_key: 'no-area', content: { title: 'Lost', summary: 'x' } },
      { entry_key: 'off', content: { title: 'Off', area: 'craft', search: { hidden: true } } },
    ]);
    expect(guides.map((link) => link.path)).toEqual(['/guides/craft/pov']);
  });

  it('keeps the home page’s questions in staff’s order and leaves out help-only ones', () => {
    const questions = questionsOf([
      { entry_key: 'b', content: { question: 'Second?', answer: 'B', position: 2 } },
      { entry_key: 'a', content: { question: 'First?', answer: '**A**', position: 1 } },
      { entry_key: 'c', content: { question: 'Help only?', answer: 'C', showOn: 'help' } },
    ]);
    expect(questions).toEqual([
      { question: 'First?', answer: 'A' },
      { question: 'Second?', answer: 'B' },
    ]);
  });
});

describe('handleLlmsTxt', () => {
  /** A database stand-in; a function named in failing throws, as when it can't be reached. */
  function hostWith(failing: string[] = []): LlmsHost {
    const answers: Record<string, unknown> = {
      website_content: [],
      llms_landing_slugs: ['write'],
      landing_page: {
        content: { blocks: [{ kind: 'hero', en: { title: 'Write here', intro: 'Post it.' } }] },
      },
      landing_classics_count: 12,
    };
    return {
      fetchIndexHtml: async () => new Response('<html><head><title>SiteName</title></head></html>'),
      callFunction: async (name) => {
        if (failing.includes(name)) throw new Error('offline');
        return answers[name];
      },
    };
  }

  it('answers plain text a crawler may keep for a day, built from the live pages', async () => {
    const response = await handleLlmsTxt(new Request('https://example.test/llms.txt'), hostWith());
    expect(response.headers.get('Content-Type')).toBe('text/plain; charset=utf-8');
    expect(response.headers.get('Cache-Control')).toBe('public, max-age=86400');
    const text = await response.text();
    expect(text.startsWith('# SiteName\n')).toBe(true);
    expect(text).toContain('- [Write here](https://example.test/c/write): Post it.');
    expect(text).toContain('- 12 public-domain classics');
  });

  it('leaves out a page that rests (S1-E20-19)', async () => {
    const host = hostWith();
    const response = await handleLlmsTxt(new Request('https://example.test/llms.txt'), {
      ...host,
      callFunction: async (name, body) =>
        name === 'llms_landing_slugs' ? ['apps', 'write'] : host.callFunction(name, body),
    });
    const text = await response.text();
    expect(text).toContain('https://example.test/c/write');
    expect(text).not.toContain('/c/apps');
  });

  it('still answers, with the facts and main pages, when the database can’t be reached', async () => {
    const response = await handleLlmsTxt(
      new Request('https://example.test/llms.txt'),
      hostWith(['website_content', 'llms_landing_slugs', 'landing_classics_count']),
    );
    expect(response.status).toBe(200);
    const text = await response.text();
    expect(text).toContain('## Main pages');
    expect(text).not.toContain('## About the platform');
  });
});
