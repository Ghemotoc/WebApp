/**
 * Tests for seriesFacts (NEWLOOK-5b, board B20): the series page's state, rating, genre, chapter
 * total and which book its main button opens.
 */
import { describe, expect, it } from 'vitest';

import type { StoryLibraryState, StoryPlace } from '@/features/library/api/library';

import type { PublicSeriesBook } from '../api/series';

import {
  seriesChapterTotal,
  seriesGenreSlug,
  seriesNextStep,
  seriesRating,
  seriesStatus,
} from './seriesFacts';

/** A book with the fields the facts read; the rest are plain defaults. */
function book(overrides: Partial<PublicSeriesBook>): PublicSeriesBook {
  return {
    storyId: 'id',
    slug: 'book',
    title: 'Book',
    bookNumber: 1,
    blurb: '',
    completionStatus: 'completed',
    rating: 'all_ages',
    genreSlugs: [],
    languageCode: 'en',
    chapterCount: 3,
    firstChapterCode: 'c1',
    coverKind: 'automatic',
    coverStyle: null,
    titleFont: null,
    drawnCover: null,
    ...overrides,
  };
}

/** A place 93% through chapter 14. */
const place = {
  chapterCode: 'c14',
  number: 14,
  total: 15,
  lastChapterNumber: null,
  kindPlace: { kind: 'chapter', kindNumber: 14, lastKindNumber: null },
  percent: 93,
  deviceKind: 'computer',
  savedAt: '2026-12-05T20:00:00Z',
  nextCode: 'c15',
  nextKindPlace: null,
} as unknown as StoryPlace;

/** A library state on the given shelf, with or without the place. */
function state(shelf: StoryLibraryState['shelf'], withPlace: boolean): StoryLibraryState {
  return { shelf, place: withPlace ? place : null, thanksSent: false };
}

const first = book({ slug: 'one', bookNumber: 1, genreSlugs: ['mystery', 'drama'] });
const second = book({
  slug: 'two',
  bookNumber: 2,
  completionStatus: 'ongoing',
  rating: '13_plus',
  chapterCount: 15,
});

describe('the series facts', () => {
  it('a series is ongoing while any of its books is', () => {
    expect(seriesStatus([first, second])).toBe('ongoing');
    expect(seriesStatus([first])).toBe('completed');
  });

  it('a series takes its oldest book’s rating', () => {
    expect(seriesRating([first, second])).toBe('13_plus');
    expect(seriesRating([])).toBeNull();
  });

  it('a series takes its first book’s first genre and adds up the chapters', () => {
    expect(seriesGenreSlug([first, second])).toBe('mystery');
    expect(seriesChapterTotal([first, second])).toBe(18);
  });
});

describe('which book the main button opens', () => {
  it('a new reader starts the first book', () => {
    expect(seriesNextStep([first, second], [null, null])).toEqual({ kind: 'start', book: first });
  });

  it('a reader part way through book 2 continues there', () => {
    const step = seriesNextStep(
      [first, second],
      [state('finished', false), state('reading', true)],
    );
    expect(step).toEqual({ kind: 'continue', book: second, place });
  });

  it('a reader who finished book 1 starts book 2', () => {
    const step = seriesNextStep([first, second], [state('finished', true), null]);
    expect(step).toEqual({ kind: 'start', book: second });
  });

  it('a reader who finished every book reads the first again', () => {
    const finished = state('finished', false);
    expect(seriesNextStep([first, second], [finished, finished])).toEqual({
      kind: 'again',
      book: first,
    });
  });

  it('a series with no chapter to open has no button', () => {
    expect(seriesNextStep([book({ firstChapterCode: null })], [null])).toBeNull();
  });
});
