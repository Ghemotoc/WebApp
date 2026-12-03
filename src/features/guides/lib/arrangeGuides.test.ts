/**
 * Unit tests for the Guides pages' order (story GUIDES-2): areas by staff's order without the home
 * entry, guides area by area, guides in a taken-down area left out, and "Next".
 */
import { describe, expect, it } from 'vitest';

import type { GuideContent } from '@/schemas/guides';

import {
  arrangeGuides,
  nextGuidesFor,
  pickedGuides,
  type GuideAreaEntry,
  type GuideEntry,
} from './arrangeGuides';

/** A live entry with just what the rules read. */
function entry<Content>(entryKey: string, content: Content) {
  return {
    entryKey,
    marketCode: '',
    languageCode: 'en',
    showFrom: '2026-11-28',
    showUntil: null,
    content,
  };
}

/** A guide in an area at a place in it. */
function guide(entryKey: string, area: string, order: number, related: string[] = []): GuideEntry {
  return entry(entryKey, { area, order, related } as unknown as GuideContent);
}

/** An area at a place. */
function area(entryKey: string, order: number): GuideAreaEntry {
  return entry(entryKey, { title: entryKey, summary: '', order });
}

describe('arrangeGuides', () => {
  it('orders areas by staff’s order, keeps the home entry apart and follows the areas with the guides', () => {
    const arranged = arrangeGuides({
      areas: [area('characters', 2), area('home', 0), area('start', 1)],
      guides: [
        guide('villains', 'characters', 1),
        guide('ideas', 'start', 2),
        guide('opening', 'start', 1),
      ],
      authors: [],
    });
    expect(arranged.areas.map((item) => item.entryKey)).toEqual(['start', 'characters']);
    expect(arranged.home?.entryKey).toBe('home');
    expect(arranged.guides.map((item) => item.entryKey)).toEqual(['opening', 'ideas', 'villains']);
  });

  it('leaves out a guide whose area is not live, because its address would lead nowhere', () => {
    const arranged = arrangeGuides({
      areas: [area('start', 1)],
      guides: [guide('opening', 'start', 1), guide('lost', 'gone', 1)],
      authors: [],
    });
    expect(arranged.guides.map((item) => item.entryKey)).toEqual(['opening']);
  });
});

describe('nextGuidesFor', () => {
  const guides = [
    guide('a', 'start', 1),
    guide('b', 'start', 2),
    guide('c', 'start', 3),
    guide('d', 'plays', 1),
  ];

  it('takes staff’s related guides first, live ones only', () => {
    const withRelated = guide('a', 'start', 1, ['d', 'missing', 'c']);
    expect(nextGuidesFor(withRelated, guides).map((item) => item.entryKey)).toEqual(['d', 'c']);
  });

  it('otherwise takes the next guides in the area, wrapping round', () => {
    expect(nextGuidesFor(guides[2] as GuideEntry, guides).map((item) => item.entryKey)).toEqual([
      'a',
      'b',
    ]);
  });
});

describe('pickedGuides (GUIDES-5)', () => {
  it('keeps only the guides picked for the place, in order, up to the count', () => {
    const picked = (key: string, picks: string[]) =>
      entry(key, { picks } as unknown as GuideContent) as GuideEntry;
    const guides = [
      picked('one', ['home']),
      picked('two', ['hub']),
      picked('three', ['home', 'hub']),
      picked('four', ['home']),
    ];
    expect(pickedGuides(guides, 'home', 2).map((item) => item.entryKey)).toEqual(['one', 'three']);
    expect(pickedGuides(guides, 'hub', 4).map((item) => item.entryKey)).toEqual(['two', 'three']);
    expect(pickedGuides(guides, 'guides_home', 3)).toEqual([]);
  });
});
