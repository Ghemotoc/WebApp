/**
 * The shape of the answers the server sends along with a page (SPEED-2; Robert, 22 Dec 2026: "The
 * site is very slow"), shared by the server that writes them and the browser that reads them.
 *
 * Why: a page used to arrive empty, download the app, and only then ask the database for its words
 * and stories, one trip after another. The server now asks those same questions while it builds
 * the page and puts the answers in it, so the app draws them without another trip.
 * Who uses it: server/start-data.ts (writes the element) and src/lib/startData.ts (reads it).
 * What it calls: nothing.
 */

/** The id of the <script type="application/json"> element that holds the answers. */
export const START_DATA_ELEMENT_ID = 'start-data';

/**
 * The id of the <nav> element with the page's links (S1-E5-35; server/page-links.ts). index.html
 * and src/styles/index.css keep it out of sight under this name.
 */
export const START_LINKS_ELEMENT_ID = 'start-links';

/** The visitor's country and region with their signed tokens, as /api/signup-context answers them. */
export interface StartCountry {
  country: string | null;
  token: string | null;
  /** The province or state in Canada and the US, for its own age rules (REGION-1). */
  region: string | null;
  regionToken: string | null;
  ipToken: string | null;
}

/** Everything the server sends along with one page. */
export interface StartData {
  /** The language the answers were read in; another page language asks the database itself. */
  language: string;
  /** The visitor's country, or null when the server has no secret to sign it with. */
  country: StartCountry | null;
  /** Answers by request (see startRequestKey), the same for a visitor and a member. */
  everyone: Record<string, unknown>;
  /** Answers by request that hold only for someone who isn't signed in. */
  visitors: Record<string, unknown>;
}

/**
 * Names one database request, so the server's question and the app's match when they ask the same
 * thing, whatever order their parts are written in.
 *
 * @param address - the request's full address
 * @param body - the request's JSON body; empty or left out for a plain read
 * @returns for example 'rpc/browse_stories {"language":"en","list_kind":"trending"}'
 * Errors: throws when the address isn't a full address or the body isn't JSON.
 */
export function startRequestKey(address: string, body = ''): string {
  // Step 1: the table or function, without the server's own address.
  const { pathname, searchParams } = new URL(address);
  const name = pathname.replace('/rest/v1/', '');
  // Step 2: its questions in alphabetical order: the query of a read, the arguments of a function.
  const asked: Record<string, unknown> =
    body === '' ? Object.fromEntries(searchParams) : (JSON.parse(body) as Record<string, unknown>);
  return `${name} ${JSON.stringify(asked, Object.keys(asked).sort())}`;
}
