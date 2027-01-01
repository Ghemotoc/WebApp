/**
 * useRowSizeOnRead: how many books a row of the Read page asks for (S1-E20-05).
 *
 * The row itself, the page's lead line and its adverts read the same lists, and must ask for the
 * same number, or the page asks the database twice. They all ask here. The server asks the same for
 * the first screen, with Popular first as on the live site (discoverReads() in
 * server/start-data.ts); with another order the browser asks by itself.
 * Who calls it: DiscoverPage, ReadHeader, PopularShelf and CookbookShelf.
 * What it calls: usePublicSettings (discover_shelves) and lib/shelfOrder.ts.
 */
import { usePublicSettings } from '@/features/flags/hooks/usePublicSettings';

import { defaultShelfOrder, rowSizeInOrder } from '../lib/shelfOrder';

/**
 * The number of books a row asks for, in the order staff set.
 *
 * @param word - the row's word in discover_shelves ("classics"; "categories" for every genre row)
 * @returns 21 or 50
 */
export function useRowSizeOnRead(word: string): number {
  const { wordsOf } = usePublicSettings();
  return rowSizeInOrder(word, wordsOf('discover_shelves', defaultShelfOrder));
}
