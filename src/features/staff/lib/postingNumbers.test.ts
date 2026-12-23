/**
 * Tests for the posting numbers on the staff Metrics page (story S1-E15-07).
 */
import { describe, expect, it } from 'vitest';

import { type PostingWeek, postingWeeksFromAnswer } from '../api/postingNumbers';

import { isShare, postingMeasures, postingValue, readingOf } from './postingNumbers';

const answer = {
  starts_on: '2026-12-21',
  counted_on: '2026-12-22',
  regular_posters: 4,
  weekly_posters: 9,
  newcomers: 24,
  newcomers_published: 6,
  first_pieces: 3,
  second_pieces: 1,
  first_pieces_due: 0,
  first_pieces_answered: 0,
};

/** The week above, in the page's words. */
function testWeek(): PostingWeek {
  const week = postingWeeksFromAnswer([answer]).at(0);
  if (week === undefined) throw new Error('The answer holds one week.');
  return week;
}

describe('the posting numbers', () => {
  it('reads the two counts as they are', () => {
    expect(readingOf(testWeek(), 'regular')).toEqual({ count: 4, outOf: null });
    expect(postingValue(readingOf(testWeek(), 'weekly'))).toBe(9);
  });

  it('gives a share in whole per cent with both its numbers', () => {
    expect(readingOf(testWeek(), 'newcomers')).toEqual({ count: 6, outOf: 24 });
    expect(postingValue(readingOf(testWeek(), 'newcomers'))).toBe(25);
    expect(postingValue(readingOf(testWeek(), 'secondPiece'))).toBe(33);
  });

  it('has no number yet for a share of nobody, never 0%', () => {
    expect(postingValue(readingOf(testWeek(), 'firstAnswered'))).toBeNull();
  });

  it('keeps 0% when there was somebody and none did it', () => {
    expect(postingValue({ count: 0, outOf: 5 })).toBe(0);
  });

  it('knows which of the five are shares', () => {
    expect(postingMeasures.filter(isShare)).toEqual(['newcomers', 'secondPiece', 'firstAnswered']);
  });

  it('reads a broken answer as no weeks', () => {
    expect(postingWeeksFromAnswer(null)).toEqual([]);
  });
});
