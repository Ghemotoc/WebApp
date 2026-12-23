/**
 * Decides whether a page's first reads are worth making on the server (S1-E4-12, SPEED-2; BUILD
 * ORDER and TECHNOLOGY, 23 Dec 2026).
 *
 * Why: startDataFor() (server/start-data.ts) reads what the first screen will ask, 7 to 17 reads a
 * page. For a person the total stays the same, because the browser then asks for none of them. Two
 * cases would only add work for the database:
 * 1. Robots read the page and never run the app, so nobody would use the answers.
 * 2. A slow database answers too late, and the browser then asks the same questions again. So after
 *    a page whose reads were mostly late, this server makes none for a minute.
 * In both cases the page goes out with its own title and words, and the app asks for the rest.
 * Who calls it: server/start-data.ts. What it calls: nothing.
 */

/**
 * Robots and link preview tools, by the name they send. Google's page speed tool (Lighthouse) is
 * left out on purpose: it measures what a person gets.
 */
const robotNames =
  /bot|crawl|spider|slurp|chatgpt-user|claude-user|perplexity-user|mistralai-user|facebookexternalhit|whatsapp/i;

/** How long a server makes no first reads after a page whose reads were mostly late or refused. */
const REST_MILLISECONDS = 60_000;

/**
 * Until when this server rests (milliseconds, Date.now()). Each Cloudflare server keeps its own,
 * so a slow database is noticed by each of them separately.
 */
let restsUntil = 0;

/**
 * Says whether a request comes from a browser that opens the page to show it.
 *
 * @param request - the page's request
 * @returns true for a browser opening a page; false for a robot, a request without a browser's
 *   name, and a browser too old to send Sec-Fetch-Dest (it gets the page without the answers)
 */
function isBrowserOpeningPage(request: Request): boolean {
  const browserName = request.headers.get('User-Agent') ?? '';
  if (browserName === '' || robotNames.test(browserName)) return false;
  // Browsers send this header themselves; a plain robot doesn't, whatever name it gives.
  return request.headers.get('Sec-Fetch-Dest') === 'document';
}

/**
 * Says whether the server should make the first screen's reads for this page.
 *
 * @param request - the page's request
 * @returns true for a browser opening a page while the database answers in time
 */
export function shouldReadAhead(request: Request): boolean {
  return Date.now() >= restsUntil && isBrowserOpeningPage(request);
}

/**
 * Notes how a page's reads went, and starts the rest when half or more were late or failed.
 *
 * @param asked - how many reads the page made
 * @param answered - how many of them were answered in time
 */
export function noteReadsAhead(asked: number, answered: number): void {
  const missing = asked - answered;
  if (asked > 0 && missing * 2 >= asked) restsUntil = Date.now() + REST_MILLISECONDS;
}

/** For unit tests only: ends the rest, so one test's slow database doesn't reach the next. */
export function resetReadsAheadForTests(): void {
  restsUntil = 0;
}
