/**
 * The series filter on a book's Atlas lists (story PREMIUM-2b, board E42): "Everyone in this
 * book", "From the series" or "This book only", and the counts the line under it gives.
 *
 * Who calls it: SeriesListTools, and CharactersPage, BiblePage and IdeasPage to narrow their
 * lists. What it calls: nothing; plain functions over items that say whether they are from the
 * series.
 */

/** Which items a list shows. */
export type SeriesFilter = 'all' | 'fromSeries' | 'bookOnly';

/** Anything the filter can sort: characters, Story world entries, ideas. */
export interface SeriesSortable {
  fromSeries: boolean;
}

/**
 * Keeps the items the filter asks for.
 *
 * @param items - the book's items, series ones and its own
 * @param filter - the choice in the filter
 * @returns the items to show, in their original order
 */
export function filterBySeries<Item extends SeriesSortable>(
  items: readonly Item[],
  filter: SeriesFilter,
): Item[] {
  // Step 1: "Everyone in this book" keeps every item.
  if (filter === 'all') return [...items];
  // Step 2: otherwise keep only the series items, or only the book's own.
  const wantsSeries = filter === 'fromSeries';
  return items.filter((item) => item.fromSeries === wantsSeries);
}

/** How many items a list has, and how many of them come from the series. */
export interface SeriesCounts {
  total: number;
  fromSeries: number;
  own: number;
}

/**
 * Counts the items for the line under the filter ("8 characters: 5 from …, 3 only in this book").
 *
 * @param items - the book's items
 * @returns the counts
 */
export function countBySeries(items: readonly SeriesSortable[]): SeriesCounts {
  const fromSeries = items.filter((item) => item.fromSeries).length;
  return { total: items.length, fromSeries, own: items.length - fromSeries };
}
