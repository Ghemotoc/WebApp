/**
 * Where a read started, as one of six words, for "Where reads come from" on Story stats (story
 * PREMIUM-4; Robert, 30 Nov 2026; board D22).
 *
 * The privacy rule (the PREMIUM-4 spec's privacy check): the browser never sends a web address,
 * a referrer or anything else about the page before; it keeps only the kind of the last page the
 * reader was on inside the app, in memory, and sends that one word with the read.
 * Who calls it: hooks/useRememberReadSource.ts (on every page change) and hooks/useRecordRead.ts
 * (with each read). What it calls: nothing; it is pure apart from the one remembered word.
 */

/** The six kinds of place a read can start from (record_chapter_read's read_source). */
export const readSources = [
  'discover',
  'search',
  'tags',
  'profile',
  'shared_link',
  'other',
] as const;

/** One kind of place. */
export type ReadSource = (typeof readSources)[number];

/** A country and language home page, such as /ro/ro (MARKETS-2a). */
const countryHomePattern = /^\/[a-z]{2}\/[a-z]{2}\/?$/;

/** The pages that count as "Read and Home": Home, Discover and its lists, the Hub, the Library. */
const homePagePrefixes = ['/discover', '/hub', '/library'];

/** True when the path is the page itself or a page under it ("/library" and "/library/saved"). */
function isUnder(pathname: string, prefix: string): boolean {
  return pathname === prefix || pathname.startsWith(`${prefix}/`);
}

/**
 * The kind of place a page is, or null for a story's own pages (the story page and the reader),
 * which never change where a read started: going from chapter 1 to chapter 2 keeps the source.
 *
 * @param pathname - the page's path, without the query
 * @returns the kind, or null for a story's own pages
 */
export function readSourceOfPath(pathname: string): ReadSource | null {
  // Step 1: a story's own pages keep the place the reader came from.
  if (isUnder(pathname, '/s')) return null;
  // Step 2: tags first, because a tag list sits under Discover and Search too.
  if (pathname.startsWith('/discover/t/') || isUnder(pathname, '/search/tags')) return 'tags';
  if (isUnder(pathname, '/search')) return 'search';
  if (isUnder(pathname, '/u')) return 'profile';
  // Step 3: Home, Discover, the Hub and the Library are "Read and Home".
  if (pathname === '/' || countryHomePattern.test(pathname)) return 'discover';
  if (homePagePrefixes.some((prefix) => isUnder(pathname, prefix))) return 'discover';
  return 'other';
}

/** The kind of the last page the reader was on in this tab, or null before any. */
let lastPlace: ReadSource | null = null;

/**
 * Remembers the page on screen, unless it is one of a story's own pages.
 *
 * @param pathname - the page's path
 */
export function rememberReadPlace(pathname: string): void {
  const place = readSourceOfPath(pathname);
  if (place !== null) lastPlace = place;
}

/**
 * Where the read on screen started: the last page in the app before the story, or "a shared
 * link" when the tab opened straight on the story (a link from outside, or one typed in).
 *
 * @returns one of the six words
 */
export function currentReadSource(): ReadSource {
  return lastPlace ?? 'shared_link';
}

/** Forgets the remembered page; for tests. */
export function forgetReadPlace(): void {
  lastPlace = null;
}
