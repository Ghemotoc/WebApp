/**
 * seriesFacts: the facts the reader's series page works out from its books (NEWLOOK-5b, board
 * B20): the series' state, its rating, its genre, its chapter total, and which book the main
 * button opens ("Continue book 2, chapter 14").
 *
 * Plain functions, no React, so each rule has a unit test (seriesFacts.test.ts).
 * Who uses it: PublicSeriesHero, PublicSeriesPage and SeriesHeroActions. What it calls: nothing.
 */
import type { StoryLibraryState, StoryPlace } from '@/features/library/api/library';

import type { PublicSeriesBook } from '../api/series';

/** The ratings from youngest to oldest, so the series takes its oldest book's rating. */
const RATING_ORDER = ['all_ages', '13_plus', '16_plus', '18_plus'];

/**
 * The series' state: "ongoing" while any book is, else "completed".
 *
 * @param books - the books this reader may see
 * @returns the state word's key
 */
export function seriesStatus(books: PublicSeriesBook[]): 'ongoing' | 'completed' {
  return books.some((book) => book.completionStatus === 'ongoing') ? 'ongoing' : 'completed';
}

/**
 * The series' rating: the oldest rating among the books this reader may see, so the box never
 * says less than a book holds (S1-E3-06).
 *
 * @param books - the books this reader may see
 * @returns the rating, or null with no books
 */
export function seriesRating(books: PublicSeriesBook[]): string | null {
  let oldest: string | null = null;
  for (const book of books) {
    const isOlder =
      oldest === null || RATING_ORDER.indexOf(book.rating) > RATING_ORDER.indexOf(oldest);
    if (isOlder) oldest = book.rating;
  }
  return oldest;
}

/**
 * The series' genre: the first book's first genre (board B20 shows one, "Mystery").
 *
 * @param books - the books in order
 * @returns the genre's slug, or null when the first book has none
 */
export function seriesGenreSlug(books: PublicSeriesBook[]): string | null {
  return books[0]?.genreSlugs[0] ?? null;
}

/**
 * The chapters of every book together.
 *
 * @param books - the books this reader may see
 * @returns the total
 */
export function seriesChapterTotal(books: PublicSeriesBook[]): number {
  return books.reduce((total, book) => total + book.chapterCount, 0);
}

/** What the series' main button does. */
export type SeriesNextStep =
  | { kind: 'start'; book: PublicSeriesBook }
  | { kind: 'continue'; book: PublicSeriesBook; place: StoryPlace }
  | { kind: 'again'; book: PublicSeriesBook };

/**
 * Which book the main button opens: the latest book the reader stopped in and hasn't finished
 * ("Continue book 2, chapter 14"); else the first book they haven't finished, from its start;
 * else, every book finished, the first book again.
 *
 * @param books - the books in order
 * @param states - each book's library state, in the same order (null: no place, or signed out)
 * @returns the step, or null with no book to open
 */
export function seriesNextStep(
  books: PublicSeriesBook[],
  states: (StoryLibraryState | null)[],
): SeriesNextStep | null {
  // Step 1: the latest book with a place that isn't finished.
  for (let index = books.length - 1; index >= 0; index -= 1) {
    const book = books[index];
    const state = states[index] ?? null;
    if (book === undefined || state?.place === null || state === null) continue;
    if (state.shelf !== 'finished') return { kind: 'continue', book, place: state.place };
  }
  // Step 2: the first readable book not finished yet starts from its first chapter.
  const openable = books.filter((book) => book.firstChapterCode !== null);
  const unfinished = openable.find((book) => states[books.indexOf(book)]?.shelf !== 'finished');
  if (unfinished !== undefined) return { kind: 'start', book: unfinished };
  // Step 3: every book read, so the first one again.
  const first = openable[0];
  return first === undefined ? null : { kind: 'again', book: first };
}
