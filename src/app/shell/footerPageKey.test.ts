/**
 * Tests for the footer's page summaries (FOOTER-SEO-1): which row each address gets, what a page's
 * own words change, and that every row exists in English and Romanian with the same placeholders.
 */
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import englishFooterPages from '@/locales/en/footerPages.json';
import romanianFooterPages from '@/locales/ro/footerPages.json';

import {
  footerPageKeyFor,
  footerRowForMoment,
  footerRowToShow,
  type FooterPageKey,
} from './footerPageKey';
import { isStoryStatementPath } from './footerStoryPath';

describe('footerPageKeyFor', () => {
  it('gives a visitor the home page row and a member the Hub row at the home address', () => {
    expect(footerPageKeyFor('/', false)).toBe('home');
    expect(footerPageKeyFor('/', true)).toBe('hub');
    expect(footerPageKeyFor('/ro', false)).toBe('home');
  });

  it('reads the page after the language comes off the address', () => {
    expect(footerPageKeyFor('/ro/discover', false)).toBe('discover');
    expect(footerPageKeyFor('/ro/help/how-to-post', false)).toBe('helpPage');
    expect(footerPageKeyFor('/discover/', false)).toBe('discover');
  });

  it('picks the row of each kind of page', () => {
    const cases: Array<[string, FooterPageKey]> = [
      ['/c/write', 'write'],
      ['/character-names', 'write'],
      ['/character-last-names', 'write'],
      ['/character-last-names/swedish/a-ring/2', 'write'],
      ['/character-names/swedish/a-ring/2', 'write'],
      ['/discover/c/poetry', 'poetry'],
      ['/discover/g/fantasy', 'list'],
      ['/authors/ion-creanga', 'classics'],
      ['/discover/poetry/sad', 'savedSearch'],
      ['/guides/plot/endings-that-land', 'guide'],
      ['/forums/writing-craft', 'forums'],
      ['/forums/writing-craft/12', 'thread'],
      ['/forums/writing-craft/new', 'newThread'],
      ['/u/lia.writes', 'profile'],
      ['/series/the-river', 'series'],
      ['/s/the-fox/atlas/characters', 'sampleAtlas'],
      ['/write', 'desk'],
      ['/write/s/the-fox/c/c1', 'editor'],
      ['/write/s/the-fox/chapters', 'chapters'],
      ['/plan/s/the-fox', 'atlas'],
      ['/spaces/class-7b', 'spaces'],
      ['/legal/terms', 'terms'],
      ['/sign-in', 'logIn'],
    ];
    for (const [address, key] of cases) expect(footerPageKeyFor(address, true)).toBe(key);
  });

  it("leaves a story's page and the reader to the story statement", () => {
    expect(footerPageKeyFor('/s/the-fox', false)).toBe('story');
    expect(footerPageKeyFor('/ro/s/the-fox/c1', false)).toBe('story');
    expect(isStoryStatementPath('/s/the-fox/c1/p3')).toBe(true);
    expect(isStoryStatementPath('/s/the-fox/atlas/world')).toBe(false);
  });

  it('gives the live Classes page its own row, in both languages (S1-E11-58)', () => {
    expect(footerPageKeyFor('/c/teachers', false)).toBe('classes');
    expect(footerPageKeyFor('/ro/c/teachers', false)).toBe('classes');
  });

  it('gives a page it doesn\u2019t know the fallback row', () => {
    expect(footerPageKeyFor('/no-such-page', false)).toBe('fallback');
  });
});

describe('footerRowToShow', () => {
  it("keeps the address's row when the page gives every word it needs", () => {
    const values = { values: { threadTitle: 'Openings', forumName: 'Writing craft' } };
    expect(footerRowToShow('thread', values)).toBe('thread');
  });

  it('shows a row without names while the page has not given them', () => {
    expect(footerRowToShow('thread', null)).toBe('forums');
    expect(footerRowToShow('list', { values: { listName: ' ' } })).toBe('discover');
    expect(footerRowToShow('guide', { values: { guideTitle: 'Endings' } })).toBe('guides');
  });

  it('lets a page ask for its own row, as a class space does', () => {
    expect(footerRowToShow('spaces', { key: 'classSpace', values: {} })).toBe('classSpace');
  });
});

describe('footerRowForMoment', () => {
  it('names the offer on the Plans page until the last minute of 31 January, Romanian time', () => {
    const lastMinute = new Date('2027-01-31T23:59:59+02:00');
    expect(footerRowForMoment('plans', lastMinute)).toBe('plansWithOffer');
    expect(footerRowForMoment('help', lastMinute)).toBe('help');
  });

  it('no longer names it from 1 February', () => {
    expect(footerRowForMoment('plans', new Date('2027-02-01T00:00:00+02:00'))).toBe('plans');
  });
});

describe('footerPages.json', () => {
  const english: Record<string, string> = englishFooterPages.pages;
  const romanian: Record<string, string> = romanianFooterPages.pages;
  const placeholdersOf = (text: string) =>
    [...new Set([...text.matchAll(/{{(\w+)}}/g)].map((match) => match[1]))].sort();

  it('has every row in both languages, with the same placeholders', () => {
    expect(Object.keys(romanian).sort()).toEqual(Object.keys(english).sort());
    for (const key of Object.keys(english)) {
      expect(placeholdersOf(romanian[key] ?? '')).toEqual(placeholdersOf(english[key] ?? ''));
    }
  });

  it('names the offer in its own row only, in every language', () => {
    const files = import.meta.glob<{ pages: Record<string, string> }>(
      '/src/locales/*/footerPages.json',
      { eager: true, import: 'default' },
    );
    expect(Object.keys(files)).toHaveLength(10);
    for (const { pages } of Object.values(files)) {
      expect(pages.plansWithOffer).toContain('2027');
      expect(pages.plansWithOffer?.startsWith(pages.plans ?? 'missing')).toBe(true);
      const otherRows = Object.entries(pages).filter(([key]) => key !== 'plansWithOffer');
      for (const [, text] of otherRows) expect(text).not.toContain('2027');
    }
  });

  it('names the site through its setting, never by name', () => {
    for (const text of [...Object.values(english), ...Object.values(romanian)]) {
      expect(text).not.toContain(brand.productName);
    }
  });
});
