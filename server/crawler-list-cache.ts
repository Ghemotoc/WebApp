/**
 * Keeps the answers a crawler's page needs for its links, so many crawlers cost the database few
 * reads (S1-E5-35; asked for by TECHNOLOGY, 26 Dec 2026).
 *
 * Why: a crawler's page asks the database for the stories, writers and guides it links to
 * (server/start-data.ts).
 * One read takes about a second, crawlers ask for more than 100,000 pages a day, and the classics
 * list alone has over 1,200 parts in each of ten languages. A question with no
 * language in it, such as a story's own, is kept once for the pages of all ten. A list is kept once
 * for each language, the classics included, because they start with the page's language (S1-E5-39).
 * How: the answer is kept in Cloudflare's own cache, under the whole question and the visitor's
 * country. The country belongs in it: a book hidden in one country must not show there because a
 * crawler from another country asked first. Each Cloudflare location keeps its own copies.
 * Who gets a kept answer: only a robot's page. A person's page always asks the database.
 * Without the cache (locally, in tests, or when it fails) the database is asked, as before.
 * Who calls it: server/start-data.ts, for a robot's reads. What it calls: Cloudflare's cache.
 * Nothing about the visitor but the two letters of the country is part of a kept answer (rule 12).
 */

/** How long the classics are kept: a day, because they change only when books are loaded. */
const CLASSICS_SECONDS = 24 * 60 * 60;

/** How long any other answer is kept: half an hour, so a removed story leaves the links soon. */
const OTHER_SECONDS = 30 * 60;

/**
 * The start of every kept answer's path, on the site's own address: then the kept answers can be
 * emptied by prefix in Cloudflare when a book must leave at once. No page lives there. The number
 * changes when the answers' shape does.
 */
const KEPT_PATH = '/crawler-lists/1/';

/** A story as the database lists it; only the part that says whether it is a classic. */
interface KeptStory {
  writer?: { classic_author?: unknown };
}

/** True for a classic: its writer has no account, so the database names the real author. */
function isClassic(story: KeptStory | undefined): boolean {
  return (story?.writer?.classic_author ?? null) !== null;
}

/** The time for a row of stories: null for an empty one, which is asked again. */
function secondsForStories(answer: unknown, areClassics: (first: KeptStory) => boolean) {
  const { stories } = (answer ?? {}) as { stories?: KeptStory[] };
  const first = Array.isArray(stories) ? stories[0] : undefined;
  if (first === undefined) return null;
  return areClassics(first) ? CLASSICS_SECONDS : OTHER_SECONDS;
}

/**
 * The database functions whose answers are kept, each with the time its answer may stay, in
 * seconds; null for an answer that holds nothing and is asked again.
 */
const keptFunctions: Record<string, (answer: unknown, body: string) => number | null> = {
  // A list of stories: the classics are known by the question.
  browse_stories: (answer, body) =>
    secondsForStories(
      answer,
      () => (JSON.parse(body) as { list_kind?: string }).list_kind === 'classics',
    ),
  // A writer's other works (part 2): the same writer wrote them all.
  more_by_writer: (answer) => secondsForStories(answer, isClassic),
  // One story, asked for by its own page and by the page of each of its chapters.
  get_story_page: (answer) => {
    if (answer === null) return null;
    return isClassic(answer as KeptStory) ? CLASSICS_SECONDS : OTHER_SECONDS;
  },
  // The guides' cards and their areas (S1-E5-42).
  guide_cards: (answer) => (Array.isArray(answer) && answer.length > 0 ? OTHER_SECONDS : null),
  website_content: (answer) => (Array.isArray(answer) && answer.length > 0 ? OTHER_SECONDS : null),
};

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

/** One question a robot's page asks: the function, its arguments and its place in the cache. */
interface KeptQuestion {
  functionName: string;
  body: string;
  address: string;
}

/**
 * Keeps a good answer. An error or an answer that holds nothing is asked again.
 *
 * @param cache - Cloudflare's cache
 * @param question - what was asked
 * @param answer - a copy of the database's answer
 * Errors: none; an answer that can't be kept is only asked for again.
 */
async function keepAnswer(
  cache: ListCache,
  question: KeptQuestion,
  answer: Response,
): Promise<void> {
  try {
    if (answer.status !== 200) return;
    const text = await answer.text();
    const seconds = keptFunctions[question.functionName]?.(JSON.parse(text), question.body) ?? null;
    if (seconds === null) return;
    const headers = {
      'Content-Type': 'application/json',
      'Cache-Control': `public, max-age=${String(seconds)}`,
    };
    await cache.put(question.address, new Response(text, { headers }));
  } catch {
    console.warn('Crawler lists: an answer could not be kept.');
  }
}

/**
 * A fetch for a robot's reads: an answer comes from the cache when it is there, and is kept when it
 * isn't. Every other request is sent as it is.
 *
 * @param ask - the fetch that asks the database
 * @param site - the site's own address ("https://site.example")
 * @param country - the country the database is told, two capital letters, or null when it is told none
 * @returns a function that works like fetch
 */
export function crawlerListFetch(
  ask: typeof fetch,
  site: string,
  country: string | null,
): typeof fetch {
  return async (input, init) => {
    // Step 1: only the functions listed above, and only where there is a cache.
    const cache = cloudflareCache();
    const body = init?.body;
    const functionName = String(input).split('/rpc/')[1] ?? '';
    if (cache === null || typeof body !== 'string') return ask(input, init);
    if (!Object.hasOwn(keptFunctions, functionName)) return ask(input, init);
    // Step 2: the same question from the same country has the same answer, whichever page asks it.
    const place = `${KEPT_PATH}${country ?? 'no-country'}/${functionName}`;
    const address = `${site}${place}?asked=${encodeURIComponent(body)}`;
    const kept = await keptAnswer(cache, address);
    if (kept !== undefined) return kept;
    // Step 3: a new question goes to the database, and a good answer stays for the next robot.
    const answer = await ask(input, init);
    await keepAnswer(cache, { functionName, body, address }, answer.clone());
    return answer;
  };
}
