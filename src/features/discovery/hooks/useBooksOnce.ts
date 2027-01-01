/**
 * useBooksOnce: what a row needs so that a book shows once on a page (S1-E20-05).
 *
 * useBooksAbove() tells a row which books the rows above it show; useRowAnswer() tells the rows
 * under it what this row shows. Without a BooksOnce around the row, or without a place, both do
 * nothing: the Classics page, the genre pages and the landing pages keep their rows as they were.
 * Who calls it: DiscoverShelf and RowToCome. What it calls: lib/booksOnce.ts and the page's list of
 * answers, which components/BooksOnce.tsx holds.
 */
import { createContext, useContext, useLayoutEffect, useMemo } from 'react';

import { booksAbove, type BooksAbove, type RowAnswer, type RowAnswers } from '../lib/booksOnce';

/** What BooksOnce gives the rows inside it. */
export interface BooksOncePage {
  answers: RowAnswers;
  /** Notes what a row shows now. */
  tell: (place: number, answer: RowAnswer) => void;
  /** Forgets a row that has left the page. */
  leave: (place: number) => void;
}

/** The page a row stands on; null outside a BooksOnce. */
export const BooksOnceContext = createContext<BooksOncePage | null>(null);

/** What a row outside the rule knows: nothing to wait for and nothing to leave out. */
const nothingAbove: BooksAbove = { isWaiting: false, shownIds: new Set() };

/**
 * The books that the rows above this one show.
 *
 * @param place - the row's place from the top, or undefined for a row outside the rule
 * @returns whether to wait for a row above, and the books to leave out
 */
export function useBooksAbove(place: number | undefined): BooksAbove {
  const answers = useContext(BooksOnceContext)?.answers;
  return useMemo(
    () =>
      answers === undefined || place === undefined ? nothingAbove : booksAbove(answers, place),
    [answers, place],
  );
}

/** What stands before the IDs when an answer is written as one text. */
const idsMark = 'ids:';

/**
 * Reads an answer back from the one text it was written as.
 *
 * @param text - "loading", or the mark and the IDs with commas between them
 * @returns the answer
 */
function answerFrom(text: string): RowAnswer {
  if (!text.startsWith(idsMark)) return text as RowAnswer;
  const ids = text.slice(idsMark.length);
  return ids === '' ? [] : ids.split(',');
}

/**
 * Tells the rows under this one what it shows.
 *
 * It runs before the browser draws (a layout effect), so a row never shows a book for a moment and
 * then takes it away.
 *
 * @param place - the row's place from the top, or undefined for a row outside the rule
 * @param answer - what the row shows now
 */
export function useRowAnswer(place: number | undefined, answer: RowAnswer): void {
  const page = useContext(BooksOnceContext);
  const tell = page?.tell;
  const leave = page?.leave;
  // The IDs as one text, so that the same books in a new list aren't told again.
  const answerText = typeof answer === 'string' ? answer : `${idsMark}${answer.join(',')}`;
  useLayoutEffect(() => {
    if (place === undefined || tell === undefined) return;
    tell(place, answerFrom(answerText));
  }, [place, tell, answerText]);
  useLayoutEffect(() => {
    if (place === undefined || leave === undefined) return;
    return () => leave(place);
  }, [place, leave]);
}
