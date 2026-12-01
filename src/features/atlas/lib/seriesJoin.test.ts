/**
 * Tests for the rules behind "What <book> brings" (PREMIUM-2c, board E41).
 */
import { describe, expect, it } from 'vitest';

import type { JoinPair } from '../api/seriesJoin';

import {
  bringsAnything,
  defaultOtherChoices,
  joinAddress,
  linesToPick,
  mergePicks,
  nextJoinAddress,
  pairLines,
} from './seriesJoin';

const maraPair: JoinPair = {
  kind: 'character',
  seriesItem: {
    id: 'series-mara',
    name: 'Mara Rus',
    role: 'protagonist',
    sheet: { age_or_born: '13', voice: 'Alto', wants: 'To know who the fifteenth child is' },
    bookNumber: 1,
  },
  bookItem: {
    id: 'book-mara',
    name: 'Mara Rus',
    role: 'protagonist',
    sheet: { age_or_born: '14', voice: 'Alto', notes: 'Stopped counting after the spring' },
  },
};

describe('pairLines', () => {
  it('lists a character’s role, then the sheet lines either side filled in, in the sheet’s order', () => {
    expect(pairLines(maraPair).map((line) => line.key)).toEqual([
      'role',
      'sheet.age_or_born',
      'sheet.voice',
      'sheet.wants',
      'sheet.notes',
    ]);
  });

  it('lists an entry’s text and tags, leaving out the ones both sides leave empty', () => {
    const lines = pairLines({
      kind: 'entry',
      seriesItem: { id: 's', name: 'The salt lake', body: 'Cold.', tags: [] },
      bookItem: { id: 'b', name: 'The salt lake', body: 'Warm in August.', tags: [] },
    });
    expect(lines).toEqual([{ key: 'body', seriesValue: 'Cold.', bookValue: 'Warm in August.' }]);
  });
});

describe('linesToPick and mergePicks', () => {
  it('asks only about the lines both sides fill in differently', () => {
    expect(linesToPick(pairLines(maraPair)).map((line) => line.key)).toEqual(['sheet.age_or_born']);
  });

  it('sends the picked lines and the lines only the book has', () => {
    const lines = pairLines(maraPair);
    expect(mergePicks(lines, new Set())).toEqual({ 'sheet.notes': 'book' });
    expect(mergePicks(lines, new Set(['sheet.age_or_born']))).toEqual({
      'sheet.age_or_born': 'book',
      'sheet.notes': 'book',
    });
  });
});

describe('defaultOtherChoices', () => {
  it('moves characters and places into the series and keeps ideas in the book', () => {
    expect(
      defaultOtherChoices([
        { kind: 'character', id: 'c', name: 'Teo Stan' },
        { kind: 'entry', id: 'e', name: 'The salt lake' },
        { kind: 'idea', id: 'i', name: 'The night shift' },
      ]).map((item) => item.choice),
    ).toEqual(['move', 'move', 'keep']);
  });
});

describe('the join addresses', () => {
  it('goes through each book in turn, then back to the series Atlas', () => {
    expect(joinAddress('salt', 'book-one', ['book-two', 'book-three'])).toBe(
      '/plan/series/salt/add/book-one?next=book-two,book-three',
    );
    expect(nextJoinAddress('salt', ['book-two', 'book-three'])).toBe(
      '/plan/series/salt/add/book-two?next=book-three',
    );
    expect(nextJoinAddress('salt', [])).toBe('/plan/series/salt');
  });

  it('skips a book that brings nothing', () => {
    expect(bringsAnything({ sameName: [], others: [] })).toBe(false);
    expect(bringsAnything({ sameName: [], others: [1] })).toBe(true);
  });
});
