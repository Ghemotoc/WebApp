/**
 * BooksOnce: holds what each row of a page shows, so that a book shows once (S1-E20-05).
 *
 * It wraps the rows of Read, Home and Classics. Each row tells it which books it shows, and a lower row
 * reads that before it draws. A row that is still loading after two seconds is no longer waited
 * for: the rows under it show their books, and keep them when it comes after all, so nothing moves
 * under the reader. A book may then stand on the page twice, which is better than an empty page.
 * Who uses it: DiscoverPage, MemberHomePage, WebsiteHomePage and ClassicsShelves.
 * What it calls: lib/booksOnce.ts; the rows reach it through hooks/useBooksOnce.ts.
 */
import { useCallback, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';

import { BooksOnceContext } from '../hooks/useBooksOnce';
import { longestRowWait, type RowAnswer, type RowAnswers } from '../lib/booksOnce';

/**
 * Renders the rows with one shared note of what they show.
 *
 * @param props.children - the page's rows, each with its place from the top
 * @returns the rows
 */
export function BooksOnce({ children }: { children: ReactNode }) {
  const [answers, setAnswers] = useState<RowAnswers>({});
  // One clock for each row that is loading.
  const clocks = useRef(new Map<number, number>());

  /** Writes one row's answer; a row the others gave up on stays "late". */
  const write = useCallback((place: number, answer: RowAnswer) => {
    setAnswers((current) =>
      current[place] === 'late' ? current : { ...current, [place]: answer },
    );
  }, []);

  /** Starts a row's clock: still loading when it ends, the row is late. */
  const startClock = useCallback((place: number) => {
    if (clocks.current.has(place)) return;
    const clock = window.setTimeout(() => {
      clocks.current.delete(place);
      setAnswers((current) =>
        current[place] === 'loading' ? { ...current, [place]: 'late' } : current,
      );
    }, longestRowWait);
    clocks.current.set(place, clock);
  }, []);

  const tell = useCallback(
    (place: number, answer: RowAnswer) => {
      if (answer === 'loading') startClock(place);
      write(place, answer);
    },
    [startClock, write],
  );

  const leave = useCallback((place: number) => {
    setAnswers((current) => {
      if (current[place] === undefined || current[place] === 'late') return current;
      return Object.fromEntries(
        Object.entries(current).filter(([otherPlace]) => Number(otherPlace) !== place),
      );
    });
  }, []);

  // No clock outlives the page.
  useEffect(() => {
    const running = clocks.current;
    return () => {
      running.forEach((clock) => window.clearTimeout(clock));
      running.clear();
    };
  }, []);

  const page = useMemo(() => ({ answers, tell, leave }), [answers, tell, leave]);
  return <BooksOnceContext value={page}>{children}</BooksOnceContext>;
}
