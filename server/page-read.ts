/**
 * How the page server reads the database while a visitor waits for a page, and what goes out when
 * the database doesn't answer in time (S1-E1-05, PAGE-WAIT-1; Quinn, 23 Dec 2026).
 *
 * Why it exists: every public page's title, description and first words are read from the database
 * before the page goes out. On 23 Dec 2026, 00:44 UTC, the database stopped answering and those
 * reads had no time limit, so pages waited until the visitor left. Now one page waits a short time
 * in total, for all its reads together. The handler that asked then sends the page as it is, with
 * the standard title, exactly as when the database can't be reached, and the app fills in the rest.
 * A read that ran out of time throws: it is never taken for "no such page", so it leads to no
 * noindex, no redirect and no title of a story whose rules weren't read.
 * Who calls it: the Pages Functions (pageReadLimit), the head and preview files in server/
 * (readForPage, standInPage), sitemap.ts and llms-txt.ts (readForCrawlerFile).
 * What it calls: fetch. Never logged: the request, the visitor or the answer (CLAUDE.md rule 12).
 */
import type { DatabaseSettings } from './link-preview.ts';

/**
 * How long a page may wait for the database in total. On 23 Dec 2026, with a healthy database, story
 * pages took 1.8 to 2.5 seconds, so a shorter wait would often send search engines a page without
 * its words (Quinn). It can come down once the lists are faster (S1-E4-12).
 */
export const PAGE_READ_LIMIT_MILLISECONDS = 6000;

/** How long one read of a file for search engines may take: those lists are long. */
export const CRAWLER_FILE_LIMIT_MILLISECONDS = 20_000;

/**
 * Starts the waiting time of one page. A Pages Function calls it once a request and hands it on
 * with the database settings, so every read of that page ends at the same moment.
 *
 * @returns the signal that ends the page's reads
 */
export function pageReadLimit(): AbortSignal {
  return AbortSignal.timeout(PAGE_READ_LIMIT_MILLISECONDS);
}

/**
 * Sends one database read for a page a visitor is waiting for.
 *
 * @param settings - the database settings, with the page's waiting time and the fetch it shares; a
 *   host that set no time (the unit tests) gives each read a time of its own
 * @param address - the database's REST address
 * @param options - the request's method, headers and body, as fetch takes them
 * @returns the database's answer
 * Errors: throws when the database can't be reached or the time is up; reading the answer's body
 *   throws too once the time is up. Every page handler catches it.
 */
export function readForPage(
  settings: Pick<DatabaseSettings, 'giveUp' | 'fetch'>,
  address: string,
  options: RequestInit = {},
): Promise<Response> {
  const signal = settings.giveUp ?? pageReadLimit();
  // The page's shared fetch, when its first screen asks the same questions (start-data.ts, SPEED-2).
  return (settings.fetch ?? fetch)(address, { ...options, signal });
}

/**
 * Sends one database read for a file only crawlers ask for (the sitemap, robots.txt, llms.txt).
 *
 * @param address - the database's REST address
 * @param options - the request's method, headers and body, as fetch takes them
 * @returns the database's answer
 * Errors: throws when the database can't be reached or takes longer than the limit.
 */
export function readForCrawlerFile(address: string, options: RequestInit): Promise<Response> {
  return fetch(address, {
    ...options,
    signal: AbortSignal.timeout(CRAWLER_FILE_LIMIT_MILLISECONDS),
  });
}

/**
 * The page that goes out when the database didn't answer: the app's page as it is, kept by no
 * browser or cache, so the next visit asks again.
 *
 * @param html - the app's page
 * @param status - its status
 * @param headers - its headers
 * @returns the answer
 */
export function standInPage(html: string, status: number, headers: HeadersInit): Response {
  const kept = new Headers(headers);
  kept.set('Cache-Control', 'no-store');
  return new Response(html, { status, headers: kept });
}
