/**
 * The page numbers of a story list: which page an address names, which numbers a page shows and
 * where each leads (S1-E5-35, 26 Dec 2026).
 *
 * Why: "Show 20 more" is a button, so a crawler never got past a list's first 20 stories, and the
 * classics list holds about 24,000. Each part of a list now has an address of its own ("?page=3").
 * The numbers jump by 1, 2, 10 and 100, so every page is a few steps from the first.
 * Who uses it: the See all pages (PageNumbers, useStoryList) and the server's first HTML
 * (server/page-links.ts, server/start-data.ts and the lists' head files), so both name the same
 * pages. What it calls: nothing.
 */

/** Stories on one page of a list: what "Show 20 more" adds, too (user story 1.5). */
export const storiesPerPage = 20;

/** The highest page an address may name; a higher number opens the first page. */
const HIGHEST_PAGE = 5000;

/** How far the numbers beside the current one reach. */
const steps = [1, 2, 10, 100] as const;

/** Every part of a list's query string that narrows or reorders it (listAddresses.ts). */
const filterNames = [
  'category',
  'cook',
  'country',
  'genre',
  'language',
  'length',
  'mood',
  'q',
  'rating',
  'sort',
  'status',
  'upto',
  'without',
] as const;

/**
 * The page an address names.
 *
 * @param search - the address's query
 * @returns the page, 1 for an address that names none or a wrong one; null while a filter or a
 *   sort narrows the list, which has no page numbers (a crawler would walk every combination)
 */
export function pageFromSearch(search: URLSearchParams): number | null {
  if (filterNames.some((name) => search.has(name))) return null;
  const asked = search.get('page') ?? '';
  if (!/^[1-9]\d{0,3}$/.test(asked)) return 1;
  const page = Number(asked);
  return page <= HIGHEST_PAGE ? page : 1;
}

/**
 * How many stories come before a page.
 *
 * @param page - the page, or null for a list without page numbers
 * @returns the number of stories; 0 for the first page and without page numbers
 */
export function storiesBefore(page: number | null): number {
  return page === null ? 0 : (page - 1) * storiesPerPage;
}

/**
 * A list's last page.
 *
 * @param total - how many stories the list holds
 * @returns the page, at least 1
 */
export function lastPageOf(total: number): number {
  return Math.min(HIGHEST_PAGE, Math.max(1, Math.ceil(total / storiesPerPage)));
}

/**
 * The numbers one page shows: the first, the last, its own and those 1, 2, 10 and 100 away.
 *
 * @param current - the page
 * @param last - the list's last page
 * @returns the numbers in order; none for a list of one page
 */
export function shownPages(current: number, last: number): number[] {
  if (last <= 1) return [];
  const near = steps.flatMap((step) => [current - step, current + step]);
  const wanted = new Set([1, last, current, ...near]);
  return [...wanted]
    .filter((page) => page >= 1 && page <= last)
    .sort((first, second) => first - second);
}

/**
 * The address of one page of a list.
 *
 * @param path - the list's address without a query
 * @param page - the page
 * @returns the list's own address for the first page, else the address with "?page="
 */
export function pageAddress(path: string, page: number): string {
  return page === 1 ? path : `${path}?page=${page}`;
}
