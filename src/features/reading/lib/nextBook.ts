/**
 * nextBook: which book of a series comes after the one a reader has just finished (S1-E21-06,
 * board B06: "Start book 2").
 *
 * The database has already left out the books this reader may not see (public_series()), so this
 * file only picks; it never decides who may read what.
 * Who calls it: StoryEndWayOn. What it calls: nothing.
 */
import type { PublicSeriesBook } from '@/features/atlas/api/series';

/** A book that can be started: it has a chapter this reader may open. */
export type StartableBook = PublicSeriesBook & { firstChapterCode: string };

/**
 * The first later book with a chapter to open.
 *
 * @param books - the books this reader may see, in the writer's order
 * @param finishedSlug - the address of the book the reader has finished
 * @returns the next book, or null after the last one, or when the finished book isn't listed
 */
export function nextBookAfter(
  books: PublicSeriesBook[],
  finishedSlug: string,
): StartableBook | null {
  const finished = books.find((book) => book.slug === finishedSlug);
  if (finished === undefined) return null;
  const next = books.find(
    (book): book is StartableBook =>
      book.bookNumber > finished.bookNumber && book.firstChapterCode !== null,
  );
  return next ?? null;
}
