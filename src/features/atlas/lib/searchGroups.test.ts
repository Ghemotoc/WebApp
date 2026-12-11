/**
 * Tests for lib/searchGroups.ts: search results grouped by type (story S1-E17-30) and narrowed
 * by the parts of the plan ticked in "Search in" (NEWLOOK-8b, board E34).
 */
import { describe, expect, it } from 'vitest';

import type { SearchResult } from '../api/search';

import { groupSearchResults, resultsInParts, searchParts } from './searchGroups';

/** A result of a kind with a title. */
const result = (kind: SearchResult['kind'], title: string): SearchResult => ({
  kind,
  ref: title,
  chapter: null,
  title,
  snippet: title,
});

describe('groupSearchResults', () => {
  it('groups results by type in the order the types first appear', () => {
    const groups = groupSearchResults([
      result('character', 'Ana'),
      result('character', 'Bogdan'),
      result('entry', 'Farul'),
      result('idea', 'Cine?'),
    ]);
    expect(groups.map((group) => [group.kind, group.results.map((each) => each.title)])).toEqual([
      ['character', ['Ana', 'Bogdan']],
      ['entry', ['Farul']],
      ['idea', ['Cine?']],
    ]);
  });

  it('gives no groups for no results', () => {
    expect(groupSearchResults([])).toEqual([]);
  });
});

describe('resultsInParts', () => {
  const every = [
    result('character', 'Ana'),
    result('chapter', 'Focul'),
    result('scene', 'Pe stâncă'),
    result('marketing', 'Blurb'),
  ];

  it('keeps every result while every part is ticked', () => {
    expect(resultsInParts(every, searchParts)).toEqual(every);
  });

  it('keeps a chapter’s scenes with Chapters', () => {
    expect(resultsInParts(every, ['chapters']).map((each) => each.title)).toEqual([
      'Focul',
      'Pe stâncă',
    ]);
  });

  it('keeps relationships under Relationships, apart from Characters (board E34)', () => {
    const withLinks = [result('character', 'Ana'), result('relationship', 'Ana & Bogdan')];
    expect(resultsInParts(withLinks, ['relationships']).map((each) => each.title)).toEqual([
      'Ana & Bogdan',
    ]);
    expect(resultsInParts(withLinks, ['characters']).map((each) => each.title)).toEqual(['Ana']);
  });

  it('keeps nothing when no part is ticked', () => {
    expect(resultsInParts(every, [])).toEqual([]);
  });
});
