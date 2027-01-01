/**
 * A book shows once on a page (S1-E20-05; the DESIGN review's drawing R5, approved by Robert on
 * 31 Dec 2026): a row leaves out the books that the rows above it show.
 *
 * The rows of a page are numbered from the top, and each says what it shows. This file works out
 * what a row leaves out; it knows nothing of React or of the database.
 * What doesn't count: a member's own rows (Continue reading, the writers they follow, "Because you
 * read") and the featured block. They take no book from a row, and they lose none.
 * Who calls it: hooks/useBooksOnce.ts, components/BooksOnce.tsx and DiscoverShelf.
 * What it calls: nothing.
 */

/**
 * What a row says about itself:
 * 'loading': its books aren't here yet;
 * 'waiting': its books are here, but a row above it is still loading;
 * 'late': it took too long, so the rows under it stopped waiting and don't count its books;
 * a list: the IDs of the books it shows, an empty one for a row that is hidden or failed.
 */
export type RowAnswer = 'loading' | 'waiting' | 'late' | readonly string[];

/** What every row of the page said so far, by its place from the top. */
export type RowAnswers = Readonly<Record<number, RowAnswer>>;

/** How long the rows under a row wait for it (Quinn, 1 Jan 2027: a repeat is better than a gap). */
export const longestRowWait = 2000;

/** The fewest books a row still shows once books were left out of it (Quinn, 1 Jan 2027). */
export const fewestBooksLeft = 5;

/** What a row needs to know about the rows above it. */
export interface BooksAbove {
  /** True while a row above hasn't said what it shows. */
  isWaiting: boolean;
  /** The books the rows above show. */
  shownIds: ReadonlySet<string>;
}

/**
 * The books that the rows above a place show.
 *
 * @param answers - what every row said so far
 * @param place - the row's place from the top
 * @returns whether to wait, and the books to leave out
 */
export function booksAbove(answers: RowAnswers, place: number): BooksAbove {
  const above = Object.entries(answers)
    .filter(([otherPlace]) => Number(otherPlace) < place)
    .map(([, answer]) => answer);
  return {
    isWaiting: above.some((answer) => answer === 'loading' || answer === 'waiting'),
    shownIds: new Set(above.flatMap((answer) => (typeof answer === 'string' ? [] : answer))),
  };
}

/**
 * A row's books without those that stand higher on the page.
 *
 * @param stories - the row's books, in its own order
 * @param shownIds - the books the rows above show
 * @returns the books left, in the same order; none when so few are left that the row hides
 */
export function withoutShown<Story extends { id: string }>(
  stories: readonly Story[],
  shownIds: ReadonlySet<string>,
): Story[] {
  const left = stories.filter((story) => !shownIds.has(story.id));
  // A row that loses nothing keeps its own rule about few books (lib/shelfMinimum.ts).
  const isTooShort = left.length < stories.length && left.length < fewestBooksLeft;
  return isTooShort ? [] : left;
}
