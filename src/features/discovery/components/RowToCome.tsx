/**
 * RowToCome: keeps a row's place among the rows that don't repeat a book while the row can't even
 * ask for its books yet (S1-E20-05).
 *
 * Popular waits for the reader's country and Cookbooks for its count. Without this the rows under
 * them would think that nothing is coming, show their books and then change them. It draws nothing.
 * Who uses it: PopularShelf and CookbookShelf. What it calls: useRowAnswer.
 */
import { useRowAnswer } from '../hooks/useBooksOnce';

/**
 * Tells the rows under it to wait.
 *
 * @param props.place - the row's place from the top, or undefined outside the rule
 * @returns nothing
 */
export function RowToCome({ place }: { place: number | undefined }) {
  useRowAnswer(place, 'loading');
  return null;
}
