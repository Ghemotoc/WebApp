/**
 * Keeps the lists of stories a crawler's page needs, so many crawlers cost the database few reads
 * (S1-E5-35; asked for by TECHNOLOGY, 26 Dec 2026).
 *
 * Why: a crawler's page asks the database for its stories to link to them (server/start-data.ts).
 * One read takes about a second, crawlers ask for more than 100,000 pages a day, and the classics
 * list alone has over 1,200 parts in each of ten languages. The classics are the same list in every
 * language, so one kept answer serves all ten.
 * How: the answer is kept in Cloudflare's own cache, under the whole question and the visitor's
 * country. The country belongs in it: a book hidden in one country must not show there because a
 * crawler from another country asked first. Each Cloudflare location keeps its own copies.
 * Who gets a kept answer: only a robot's page. A person's page always asks the database.
 * Without the cache (locally, in tests, or when it fails) the database is asked, as before.
 * Who calls it: server/start-data.ts, for a robot's reads. What it calls: Cloudflare's cache.
 * Nothing about the visitor but the two letters of the country is part of a kept answer (rule 12).
 */

/** How long the classics are kept: a day, because the list changes only when books are loaded. */
const CLASSICS_SECONDS = 24 * 60 * 60;

/** How long any other list is kept: half an hour, so a removed story leaves the links soon. */
const OTHER_LISTS_SECONDS = 30 * 60;

/**
 * The start of every kept answer's path, on the site's own address: then the kept lists can be
 * emptied by prefix in Cloudflare when a book must leave at once. No page lives there. The number
 * changes when the answers' shape does.
 */
const KEPT_PATH = '/crawler-lists/1/';

/** The end of the database address whose answers are kept. */
const LIST_ADDRESS_END = '/rpc/browse_stories';

/** The two things this file asks of Cloudflare's cache. */
type ListCache = Pick<Cache, 'match' | 'put'>;

/**
 * Cloudflare's cache for this location.
 *
 * @returns the cache, or null where there is none (Node, the tests)
 */
function cloudflareCache(): ListCache | null {
  const found = (globalThis as { caches?: { default?: ListCache } }).caches;
  return found?.default ?? null;
}

/**
 * How long one list may be kept.
 *
 * @param body - the question, as sent to the database
 * @returns the time in seconds
 */
function secondsFor(body: string): number {
  const { list_kind: kind } = JSON.parse(body) as { list_kind?: string };
  return kind === 'classics' ? CLASSICS_SECONDS : OTHER_LISTS_SECONDS;
}

/**
 * Looks for a kept answer.
 *
 * @param cache - Cloudflare's cache
 * @param address - the kept answer's address
 * @returns the answer, or undefined when there is none or the cache fails
 */
async function keptAnswer(cache: ListCache, address: string): Promise<Response | undefined> {
  try {
    return await cache.match(address);
  } catch {
    console.warn('Crawler lists: the cache could not be read.');
    return undefined;
  }
}

/**
 * Keeps a good answer: a list with stories in it. An error or an empty list is asked again.
 *
 * @param cache - Cloudflare's cache
 * @param address - the address to keep it under
 * @param answer - a copy of the database's answer
 * @param seconds - how long to keep it
 * Errors: none; an answer that can't be kept is only asked for again.
 */
async function keepList(
  cache: ListCache,
  address: string,
  answer: Response,
  seconds: number,
): Promise<void> {
  try {
    if (answer.status !== 200) return;
    const text = await answer.text();
    const { stories } = JSON.parse(text) as { stories?: unknown[] };
    if (!Array.isArray(stories) || stories.length === 0) return;
    const headers = {
      'Content-Type': 'application/json',
      'Cache-Control': `public, max-age=${String(seconds)}`,
    };
    await cache.put(address, new Response(text, { headers }));
  } catch {
    console.warn('Crawler lists: an answer could not be kept.');
  }
}

/**
 * A fetch for a robot's reads: a list of stories comes from the cache when it is there, and is kept
 * when it isn't. Every other request is sent as it is.
 *
 * @param ask - the fetch that asks the database
 * @param site - the site's own address ("https://ghemotoc.example")
 * @param country - the country the database is told, two capital letters, or null when it is told none
 * @returns a function that works like fetch
 */
export function crawlerListFetch(
  ask: typeof fetch,
  site: string,
  country: string | null,
): typeof fetch {
  return async (input, init) => {
    // Step 1: only a list of stories, and only where there is a cache.
    const cache = cloudflareCache();
    const body = init?.body;
    if (cache === null || typeof body !== 'string') return ask(input, init);
    if (!String(input).endsWith(LIST_ADDRESS_END)) return ask(input, init);
    // Step 2: the same question from the same country has the same answer in every language's page.
    const address = `${site}${KEPT_PATH}${country ?? 'no-country'}?list=${encodeURIComponent(body)}`;
    const kept = await keptAnswer(cache, address);
    if (kept !== undefined) return kept;
    // Step 3: a new question goes to the database, and a good answer stays for the next robot.
    const answer = await ask(input, init);
    await keepList(cache, address, answer.clone(), secondsFor(body));
    return answer;
  };
}
