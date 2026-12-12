/**
 * Share pictures for the joining pages: "/sign-up" shows the raspberry join card and an invite
 * link "/join/<code>" the invitation card (bundle NEWLOOK-13b, board P05; Robert's canvas rule of
 * 4 Dec 2026: "Link previews: raspberry join card, plum invite card").
 *
 * Why it exists: people share the sign-up page and invite links in WhatsApp, Messenger and e-mail,
 * and those apps read the page's HTML without running its JavaScript, so without these tags the
 * link shows only the product's name. This handler takes the app's index.html, asks
 * website_link_card() for the drawn card (never a picture of a person, never an offer line) and
 * writes its Open Graph and Twitter picture tags into the page's <head>. The interface opens in
 * Romanian for everyone (CLAUDE.md, decided 17 Oct 2026), so the Romanian card is asked for, as
 * server/app-page-head.ts does for its words. An invite address also says noindex: its code is
 * meant for the people it was sent to, never for search results. If the database can't be reached,
 * or no card is drawn yet, the page goes out with no picture tags; it always loads.
 * Who calls it: functions/sign-up.ts and functions/join/[[path]].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally (npm run dev, npm run preview and the end-to-end tests).
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/website_link_card with the public anon
 * key, and the shared helpers in server/link-preview.ts.
 * Never logged: the request, the code or the visitor (CLAUDE.md rule 12).
 */
import {
  escapeHtml,
  injectIntoHead,
  linkCardFrom,
  linkCardTags,
  siteNameOf,
  type DatabaseSettings,
  type LinkCard,
} from './link-preview.ts';

/** The joining pages: the sign-up page and an invite link. */
export type JoinPage = 'join' | 'invite';

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface JoinHeadHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The drawn card for a joining page, or null while none is drawn. */
  findCard: (page: JoinPage) => Promise<LinkCard | null>;
}

/** Invite codes as links carry them: letters, digits, "-" and "_" (S1-E11-17). */
const inviteCodePattern = /^[A-Za-z0-9_-]{1,64}$/;

/** The language of the card asked for: the interface opens in Romanian (17 Oct 2026). */
const CARD_LANGUAGE = 'ro';

/**
 * Reads which joining page a path is.
 *
 * @param pathname - the request's path, for example "/sign-up" or "/join/ABC-123"
 * @returns "join" for the sign-up page, "invite" for an invite link, or null for anything else
 */
export function parseJoinAddress(pathname: string): JoinPage | null {
  // A trailing slash is the same page.
  const trimmed = pathname.replace(/\/+$/, '');
  if (trimmed === '/sign-up') return 'join';
  const match = /^\/join\/([^/]+)$/.exec(trimmed);
  if (match === null) return null;
  return inviteCodePattern.test(match[1] ?? '') ? 'invite' : null;
}

/**
 * Asks the database for a joining page's drawn card.
 *
 * @param settings - the Supabase address and public anon key
 * @param page - the sign-up page or an invite link
 * @returns the card, or null while none is drawn
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchJoinCard(
  settings: DatabaseSettings,
  page: JoinPage,
): Promise<LinkCard | null> {
  // Step 1: the public read, as a visitor (the anon key).
  const response = await fetch(`${settings.supabaseUrl}/rest/v1/rpc/website_link_card`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ wanted_kind: page, wanted_key: null, wanted_language: CARD_LANGUAGE }),
  });
  if (!response.ok) throw new Error(`website_link_card answered ${response.status}`);
  // Step 2: only a drawn picture counts.
  const card = (await response.json()) as { path: string; alt: string } | null;
  return linkCardFrom(settings.supabaseUrl, card);
}

/**
 * The tags a joining page gets.
 *
 * @param page - the sign-up page or an invite link
 * @param card - the drawn card, or null
 * @param siteName - the site's name from index.html
 * @returns the tags (an empty list for the sign-up page with no card)
 */
export function joinHeadTags(page: JoinPage, card: LinkCard | null, siteName: string): string[] {
  const tags: string[] = [];
  // Step 1: an invite's code is never for search results.
  if (page === 'invite') tags.push('<meta name="robots" content="noindex">');
  // Step 2: the drawn card, with the site's name as the share card's title.
  if (card !== null) {
    tags.push(
      `<meta property="og:type" content="website">`,
      `<meta property="og:site_name" content="${escapeHtml(siteName)}">`,
      ...linkCardTags(card),
    );
  }
  return tags;
}

/**
 * Answers a request for a joining page with the app's page and its card.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the card
 * @returns the page with its tags; unchanged for any other address, and without a picture when
 *   the database can't be reached (an invite link still says noindex)
 */
export async function handleJoinPage(request: Request, host: JoinHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a joining address goes out as it is.
  const page = await host.fetchIndexHtml();
  const joinPage = parseJoinAddress(new URL(request.url).pathname);
  if (joinPage === null || !page.ok) return page;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  if (joinPage === 'invite') headers.set('X-Robots-Tag', 'noindex');
  // Step 2: the card; when the database can't be reached the page goes out without one.
  let card: LinkCard | null = null;
  try {
    card = await host.findCard(joinPage);
  } catch {
    console.warn('Join head: the link card could not be read; the page went out without it.');
  }
  // Step 3: the tags.
  const tags = joinHeadTags(joinPage, card, siteNameOf(html));
  if (tags.length === 0) return new Response(html, { status: page.status, headers });
  return new Response(injectIntoHead(html, null, tags.join('\n    ')), {
    status: page.status,
    headers,
  });
}
