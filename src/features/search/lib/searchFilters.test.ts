/**
 * Tests for the search results' filters (user story 1.8, board A08-SearchResults): how many are
 * on, and that Rating and Length travel in the address like the others.
 */
import { describe, expect, it } from 'vitest';

import { plainList } from '@/features/discovery/lib/listAddresses';

import {
  correctionFor,
  filtersOn,
  paramsFor,
  paramsForSuggestion,
  paramsKeepingTypedTerm,
} from './searchFilters';

describe('filtersOn', () => {
  it('counts no filter on a plain search', () => {
    expect(filtersOn(plainList('search', 'sare'))).toBe(0);
  });

  it('counts Status, Language, Rating and Length, but not the sort', () => {
    const request = {
      ...plainList('search', 'sare'),
      completion: 'ongoing' as const,
      languageCode: 'ro',
      storyRating: '13_plus' as const,
      storyLength: 'short' as const,
      sortOrder: 'popular' as const,
    };
    expect(filtersOn(request)).toBe(4);
  });
});

describe('paramsFor', () => {
  it('puts Rating and Length in the address and keeps the tab', () => {
    const request = {
      ...plainList('search', 'sare'),
      storyRating: '18_plus' as const,
      storyLength: 'long' as const,
    };
    const params = paramsFor(request, 'writers');
    expect(params.get('rating')).toBe('18_plus');
    expect(params.get('length')).toBe('long');
    expect(params.get('in')).toBe('writers');
  });
});

describe('correctionFor', () => {
  const plain = new URLSearchParams('q=slat+mine');
  it('says nothing without a suggestion or while the stories load', () => {
    expect(correctionFor({ suggestion: null, typedTotal: 0, params: plain })).toBeNull();
    expect(correctionFor({ suggestion: 'salt mine', typedTotal: null, params: plain })).toBeNull();
  });

  it('shows the corrected results when the typed search found nothing', () => {
    expect(correctionFor({ suggestion: 'salt mine', typedTotal: 0, params: plain })).toBe(
      'replace',
    );
  });

  it('only offers "Did you mean" when the typed search found stories', () => {
    expect(correctionFor({ suggestion: 'salt mine', typedTotal: 3, params: plain })).toBe('offer');
  });

  it('keeps the words as typed after "Search for … instead"', () => {
    const exact = paramsKeepingTypedTerm(plain);
    expect(exact.get('exact')).toBe('1');
    expect(correctionFor({ suggestion: 'salt mine', typedTotal: 0, params: exact })).toBe('offer');
  });

  it('"Did you mean" swaps the words and drops the as-typed flag, keeping the tab', () => {
    const next = paramsForSuggestion(
      new URLSearchParams('q=dargons&in=writers&exact=1'),
      'dragons',
    );
    expect(next.get('q')).toBe('dragons');
    expect(next.get('in')).toBe('writers');
    expect(next.has('exact')).toBe(false);
  });

  it('a new filter keeps the as-typed flag', () => {
    expect(paramsFor(plainList('search', 'slat mine'), 'stories', true).get('exact')).toBe('1');
    expect(paramsFor(plainList('search', 'slat mine'), 'stories').has('exact')).toBe(false);
  });
});
