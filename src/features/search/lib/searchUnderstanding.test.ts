/**
 * Tests for searchUnderstanding (SEARCH-2c, board A08b): how the filters read from a search in
 * plain words become chips, a stories list and addresses.
 */
import { describe, expect, it } from 'vitest';

import type { ListRequest } from '@/features/discovery/api/storyLists';
import { everyLanguage } from '@/lib/storyListQuestion';

import { storiesRequest } from './searchFilters';
import {
  applyUnderstanding,
  paramsForChange,
  paramsWithoutFilter,
  requestWithUnderstanding,
  termWithCorrectedWords,
  type SearchUnderstanding,
} from './searchUnderstanding';

/** What the database reads in "finished fantasy in french about dargons". */
const understanding: SearchUnderstanding = {
  parts: [
    { kind: 'completion', text: 'finished', value: 'completed' },
    { kind: 'genre', text: 'fantasy', value: 'fantasy' },
    { kind: 'filler', text: 'in', value: null },
    { kind: 'language', text: 'french', value: 'fr' },
    { kind: 'filler', text: 'about', value: null },
    { kind: 'words', text: 'dargons', value: null },
  ],
};
const typed = 'finished fantasy in french about dargons';

describe('applyUnderstanding', () => {
  it('applies every filter and searches for the words left', () => {
    const applied = applyUnderstanding(understanding, new URLSearchParams(`q=${typed}`));
    expect(applied?.words).toBe('dargons');
    expect(applied?.filters.map((filter) => filter.kind)).toEqual([
      'completion',
      'genre',
      'language',
    ]);
  });

  it('reads nothing after "Search for … instead"', () => {
    expect(applyUnderstanding(understanding, new URLSearchParams('exact=1'))).toBeNull();
  });

  it('reads nothing when the database read nothing', () => {
    expect(applyUnderstanding(null, new URLSearchParams())).toBeNull();
  });

  it('a chip taken off puts its words back in the search', () => {
    const applied = applyUnderstanding(understanding, new URLSearchParams('plain=genre'));
    expect(applied?.words).toBe('fantasy dargons');
    expect(applied?.filters.map((filter) => filter.kind)).toEqual(['completion', 'language']);
  });

  it('a filter picked in the filter column wins over the word, which is dropped', () => {
    const applied = applyUnderstanding(understanding, new URLSearchParams('language=de'));
    expect(applied?.words).toBe('dargons');
    expect(applied?.filters.map((filter) => filter.kind)).toEqual(['completion', 'genre']);
  });

  it('with every chip taken off, the search is as typed, joining words included', () => {
    const params = new URLSearchParams('plain=genre,language,completion');
    expect(applyUnderstanding(understanding, params)).toBeNull();
  });
});

describe('requestWithUnderstanding', () => {
  it('sets the filters on the search for the words left', () => {
    const params = new URLSearchParams();
    const applied = applyUnderstanding(understanding, params);
    if (applied === null) throw new Error('expected filters');
    const request = requestWithUnderstanding(storiesRequest(applied.words, params), applied);
    expect(request).toMatchObject({
      kind: 'search',
      key: 'dargons',
      completion: 'completed',
      genreSlug: 'fantasy',
      languageCode: 'fr',
    });
  });

  it('with no words left, lists the most read stories with those filters, in every language', () => {
    const onlyGenre: SearchUnderstanding = {
      parts: [{ kind: 'genre', text: 'fantasy', value: 'fantasy' }],
    };
    const params = new URLSearchParams();
    const applied = applyUnderstanding(onlyGenre, params);
    if (applied === null) throw new Error('expected a filter');
    const request = requestWithUnderstanding(storiesRequest(applied.words, params), applied);
    expect(request).toMatchObject({
      kind: 'popular',
      key: null,
      sortOrder: 'popular',
      genreSlug: 'fantasy',
      languageCode: everyLanguage,
    });
  });
});

describe('category and length', () => {
  it('a category and a length read from "poezii scurte despre mare" set their fields', () => {
    const poems: SearchUnderstanding = {
      parts: [
        { kind: 'category', text: 'poezii', value: 'poetry' },
        { kind: 'length', text: 'scurte', value: 'short' },
        { kind: 'filler', text: 'despre', value: null },
        { kind: 'words', text: 'mare', value: null },
      ],
    };
    const params = new URLSearchParams();
    const applied = applyUnderstanding(poems, params);
    if (applied === null) throw new Error('expected filters');
    expect(applied.words).toBe('mare');
    const request = requestWithUnderstanding(storiesRequest(applied.words, params), applied);
    expect(request).toMatchObject({ categorySlug: 'poetry', storyLength: 'short', key: 'mare' });
  });

  it('a length picked in the filter column wins over the word', () => {
    const long: SearchUnderstanding = {
      parts: [
        { kind: 'length', text: 'long', value: 'long' },
        { kind: 'words', text: 'sea', value: null },
      ],
    };
    const applied = applyUnderstanding(long, new URLSearchParams('length=short'));
    expect(applied?.filters).toEqual([]);
    expect(applied?.words).toBe('sea');
  });
});

describe('termWithCorrectedWords', () => {
  it('puts the corrected word in place, keeping the filters where they were typed', () => {
    const applied = applyUnderstanding(understanding, new URLSearchParams());
    if (applied === null) throw new Error('expected filters');
    expect(termWithCorrectedWords(applied, 'dragons')).toBe(
      'finished fantasy in french about dragons',
    );
  });

  it('with a different number of words, keeps the filters and adds the suggestion', () => {
    const applied = applyUnderstanding(understanding, new URLSearchParams());
    if (applied === null) throw new Error('expected filters');
    expect(termWithCorrectedWords(applied, 'red dragons')).toBe(
      'finished fantasy french red dragons',
    );
  });
});

describe('addresses', () => {
  it('a chip taken off joins the others in ?plain=', () => {
    const params = paramsWithoutFilter(new URLSearchParams('q=x&plain=genre'), 'language');
    expect(params.get('plain')).toBe('genre,language');
    expect(params.get('q')).toBe('x');
  });

  /** The lists a change in the filter column starts from. */
  function listsFor(params: URLSearchParams) {
    const applied = applyUnderstanding(understanding, params);
    if (applied === null) throw new Error('expected filters');
    const base = storiesRequest(applied.words, params);
    const shown = requestWithUnderstanding(base, applied);
    return { applied, base, shown };
  }

  it('a new sort keeps the read filters out of the address, so they stay chips', () => {
    const params = new URLSearchParams(`q=${typed}`);
    const { applied, base, shown } = listsFor(params);
    const next: ListRequest = { ...shown, sortOrder: 'updated' };
    const change = { next, shown, base, applied, term: typed, tab: 'stories' as const };
    const after = paramsForChange({ ...change, isExact: false, params });
    expect(after.get('q')).toBe(typed);
    expect(after.get('sort')).toBe('updated');
    expect(after.has('status')).toBe(false);
    expect(after.has('language')).toBe(false);
    expect(after.has('genre')).toBe(false);
  });

  it('clearing a read filter in the column takes it off like its chip', () => {
    const params = new URLSearchParams(`q=${typed}`);
    const { applied, base, shown } = listsFor(params);
    const next: ListRequest = { ...shown, completion: null };
    const change = { next, shown, base, applied, term: typed, tab: 'stories' as const };
    const after = paramsForChange({ ...change, isExact: false, params });
    expect(after.get('plain')).toBe('completion');
    expect(after.has('status')).toBe(false);
  });

  it('another value for a read filter goes in the address, where it wins', () => {
    const params = new URLSearchParams(`q=${typed}`);
    const { applied, base, shown } = listsFor(params);
    const next: ListRequest = { ...shown, completion: 'ongoing' };
    const change = { next, shown, base, applied, term: typed, tab: 'stories' as const };
    const after = paramsForChange({ ...change, isExact: false, params });
    expect(after.get('status')).toBe('ongoing');
    expect(after.has('plain')).toBe(false);
  });
});
