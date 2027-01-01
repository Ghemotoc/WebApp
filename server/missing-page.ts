/**
 * What the server answers when an address has no page (story S1-E1-13; the night check of
 * 23 Dec 2026, points B and C): a real "404 Not Found" with the app's page in it, or the way to
 * the same page at its plain address.
 *
 * Why it exists: "/help/nope" or "/ro/nope" showed "Page not found" but answered 200 (found), so a
 * search engine had to guess that there is no page. And "/ro/classics" or "/ro/search" showed "Page
 * not found" too, although the page is there at its plain address.
 * What it does not cover: a plain address the server has no function for ("/nope"). Cloudflare
 * sends the app for it with 200; NotFoundPage then writes the noindex tag. Stories and profiles
 * keep their own answer (server/link-preview.ts), the same for a hidden one and one that never
 * existed, so the answer gives nothing away.
 * Who calls it: server/localised-page-function.ts, server/website-head.ts, server/landing-preview.ts
 * and server/list-page-head.ts. What it calls: src/lib/plainPageStarts.ts,
 * src/lib/linkLanguage.ts, src/lib/websitePlace.ts and injectIntoHead().
 */
import { plainPageStarts } from '../src/lib/plainPageStarts.ts';
import { LINK_LANGUAGE_PARAMETER, PAGE_LANGUAGE_PARAMETER } from '../src/lib/linkLanguage.ts';
import { pathAtPlace, pathWithoutPlace, placeOfPath } from '../src/lib/websitePlace.ts';
import { injectIntoHead } from './link-preview.ts';

/**
 * Says where an address under a language goes when its page exists only at the plain address.
 *
 * @param pathname - the request's path, for example "/ro/legal/terms"
 * @returns the plain path ("/legal/terms"), or null when the address has no language in front or
 *   no app page starts with that name ("/ro/nope")
 */
export function plainPageForward(pathname: string): string | null {
  // Step 1: only an address with a language in front can forward.
  if (placeOfPath(pathname) === null) return null;
  // Step 2: the page's own path, and the name it starts with ("legal").
  const path = pathWithoutPlace(pathname);
  const start = path.split('/')[1] ?? '';
  return plainPageStarts.has(start) ? path : null;
}

/**
 * Where an address under a language goes when its page exists only at the plain address, with the
 * language kept: "/sv/classics" goes to "/classics?lang=sv&open-in=sv". The first part gives a chat
 * app that follows the link a Swedish preview (S1-E18-40), the second opens the page in Swedish, as
 * the address promised (S1-E18-44). "/sv/about" goes straight to "/sv/c/about", because About
 * us is a landing page and has an address in every language.
 *
 * @param url - the request's address, with its query ("https://…/ro/search?q=mare")
 * @returns the path and query to forward to, or null when plainPageForward() finds no page
 */
export function plainPageLocation(url: URL): string | null {
  // Step 1: the plain page and the language in front of the address.
  const path = plainPageForward(url.pathname);
  const place = placeOfPath(url.pathname);
  if (path === null || place === null) return null;
  // Step 2: About us keeps its language in the address itself.
  if (path === '/about') return `${pathAtPlace(place, '/c/about')}${url.search}`;
  // Step 3: any other page takes it in the query. A preview language the link already names stays;
  // the page opens in the language in front of the address.
  const query = new URLSearchParams(url.search);
  if (!query.has(LINK_LANGUAGE_PARAMETER)) query.set(LINK_LANGUAGE_PARAMETER, place.language);
  query.set(PAGE_LANGUAGE_PARAMETER, place.language);
  return `${path}?${query.toString()}`;
}

/**
 * The answer for an address with no page: the app, which shows "Page not found", with the status
 * 404 and two notes that keep it out of search engines.
 *
 * @param html - the app's index.html
 * @param headers - the page's headers (Content-Type set, Content-Length and ETag taken off)
 * @returns the 404 answer
 */
export function missingPageAnswer(html: string, headers: Headers): Response {
  headers.set('X-Robots-Tag', 'noindex');
  return new Response(injectIntoHead(html, null, '<meta name="robots" content="noindex">'), {
    status: 404,
    headers,
  });
}
