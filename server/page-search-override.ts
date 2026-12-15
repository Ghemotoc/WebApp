/**
 * Staff's own search title and description for a public page, written over the automatic ones in
 * the first HTML (bundle SEO-META-1; Robert, 15 Dec 2026: "all pages have a Meta Title, Meta
 * Description ... for me to be able to edit easier").
 *
 * Why it exists: Discover, the forums, Contact us, the help centre, joining and signing in, the
 * legal pages and every genre, tag and category page get their <title> and description made
 * automatically by their own head handler (SEO-FIX-2, SEO-FIX-4 to 6). Staff can now write either
 * one per page and language in Staff › Website › Search and sharing. Rather than teach every
 * handler about it, this one step runs after the handler: it reads the page's saved words and, when
 * there are some in the language the handler wrote the page in (<html lang>), puts them into the
 * <title>, the description and the share tags (og:, twitter:). An empty field keeps the
 * handler's words, so nothing changes until staff write something.
 * The database read starts at the same time as the handler, so it adds almost no time, and it gives
 * up after a short wait: a slow or missing database never holds a page back or breaks it.
 * Who calls it: the Pages Functions for those addresses (functions/discover, forums, contact,
 * help, legal, sign-up, sign-in and discover/c|t|g) and server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/page_search_override with the public anon
 * key, src/lib/pageSearchAddress.ts and escapeHtml in server/link-preview.ts.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import {
  pageSearchAddressOf,
  takesPageSearchWords,
  withSiteNameIn,
} from '../src/lib/pageSearchAddress';
import { escapeHtml, type DatabaseSettings } from './link-preview.ts';

/** Staff's words for one page in one language; null keeps the automatic one. */
export interface PageSearchWords {
  language: string;
  title: string | null;
  description: string | null;
}

/** How long the read may take before the page goes out with its automatic words. */
const READ_TIMEOUT_MILLISECONDS = 1500;

/**
 * Reads the words staff saved for one address, in every language written.
 *
 * @param settings - the Supabase address and public anon key
 * @param pathname - the request's path, in any spelling ("/discover/", "/ro/ro/help")
 * @returns the saved words; an empty list when there are none, the settings are missing or the
 *   database didn't answer in time (never throws, so a page always goes out)
 */
export async function fetchPageSearchWords(
  settings: DatabaseSettings,
  pathname: string,
): Promise<PageSearchWords[]> {
  // Step 1: without the settings (a preview build without them), or for an address that takes no
  // words (a forum thread, a help page with its own box), there is nothing to read.
  const address = pageSearchAddressOf(pathname);
  if (settings.supabaseUrl === '' || settings.anonKey === '') return [];
  if (!takesPageSearchWords(address)) return [];
  try {
    // Step 2: the public read, as a visitor, for the address's one saved form.
    const response = await fetch(`${settings.supabaseUrl}/rest/v1/rpc/page_search_override`, {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ page_path: address }),
      signal: AbortSignal.timeout(READ_TIMEOUT_MILLISECONDS),
    });
    if (!response.ok) return [];
    // Step 3: only well-formed rows.
    const rows: unknown = await response.json();
    return Array.isArray(rows) ? rows.flatMap(pageSearchWordsFrom) : [];
  } catch {
    // A time-out or a network failure: the page keeps its automatic words.
    return [];
  }
}

/**
 * Reads one row of the answer into its typed shape.
 *
 * @param row - one element of page_search_override()
 * @returns the words in a one-item list, or an empty list for a row it can't read
 */
function pageSearchWordsFrom(row: unknown): PageSearchWords[] {
  if (typeof row !== 'object' || row === null) return [];
  const value = row as Record<string, unknown>;
  if (typeof value.language !== 'string') return [];
  const textOrNull = (text: unknown) =>
    typeof text === 'string' && text.trim() !== '' ? text.trim() : null;
  return [
    {
      language: value.language,
      title: textOrNull(value.title),
      description: textOrNull(value.description),
    },
  ];
}

/**
 * Reads the language a handler wrote the page in, from <html lang>.
 *
 * @param html - the page
 * @returns the language code ("ro", "en"), or '' when the page names none
 */
export function pageLanguageOf(html: string): string {
  return /<html[^>]*\slang="([^"]*)"/.exec(html)?.[1]?.toLowerCase() ?? '';
}

/**
 * Writes a new content="…" into every meta tag of one name or property.
 *
 * @param html - the page
 * @param attribute - 'name' or 'property'
 * @param key - the tag's name, for example "description" or "og:title"
 * @param text - the new words, already escaped for HTML
 * @returns the page with those tags changed; unchanged when it has none
 */
function withMetaContent(html: string, attribute: string, key: string, text: string): string {
  const tag = new RegExp(
    `(<meta\\s+${attribute}="${key.replace(':', '\\:')}"\\s+content=")[^"]*(")`,
    'g',
  );
  return html.replace(tag, (_whole, start: string, end: string) => `${start}${text}${end}`);
}

/**
 * Puts staff's words into a page: the title into <title>, og:title and twitter:title; the
 * description into the description, og:description and twitter:description.
 *
 * @param html - the page as its head handler wrote it
 * @param words - staff's words in the page's language
 * @param siteName - the site's name, for "{{productName}}" in the words
 * @returns the changed page
 */
export function withPageSearchWords(
  html: string,
  words: PageSearchWords,
  siteName: string,
): string {
  let changed = html;
  // Step 1: the title, kept inside the handler's own <title> element (its data attributes stay).
  if (words.title !== null) {
    const title = escapeHtml(withSiteNameIn(words.title, siteName));
    changed = changed.replace(
      /(<title[^>]*>)[^<]*(<\/title>)/,
      (_whole, start: string, end: string) => `${start}${title}${end}`,
    );
    changed = withMetaContent(changed, 'property', 'og:title', title);
    changed = withMetaContent(changed, 'name', 'twitter:title', title);
  }
  // Step 2: the description, for search results and share cards alike.
  if (words.description !== null) {
    const description = escapeHtml(withSiteNameIn(words.description, siteName));
    changed = withMetaContent(changed, 'name', 'description', description);
    changed = withMetaContent(changed, 'property', 'og:description', description);
    changed = withMetaContent(changed, 'name', 'twitter:description', description);
  }
  return changed;
}

/**
 * Reads the site's name from the page: the handler marks its <title> with data-site-name.
 *
 * @param html - the page
 * @returns the site's name, or '' when the page doesn't say
 */
function siteNameIn(html: string): string {
  return /<title[^>]*\sdata-site-name="([^"]*)"/.exec(html)?.[1] ?? '';
}

/**
 * Runs a page's head handler and the read of staff's words side by side, then puts the words
 * into the page when there are some in its language.
 *
 * @param request - the incoming GET request
 * @param settings - the Supabase address and public anon key
 * @param answer - the head handler's answer, already started
 * @param pageLanguage - the language the handler writes the page's words in, when its <html lang>
 *   doesn't say (the joining pages write English words on a page marked Romanian); by default the
 *   page's own <html lang>
 * @returns the handler's answer, with staff's words in it where there are some; any answer that
 *   isn't an HTML page (a redirect, a failure) goes out unchanged
 */
export async function withPageSearchOverride(
  request: Request,
  settings: DatabaseSettings,
  answer: Promise<Response>,
  pageLanguage?: string,
): Promise<Response> {
  // Step 1: both at once, so the read costs no extra time.
  const pathname = new URL(request.url).pathname;
  const [page, saved] = await Promise.all([answer, fetchPageSearchWords(settings, pathname)]);
  const isHtml = (page.headers.get('Content-Type') ?? '').includes('text/html');
  if (saved.length === 0 || !page.ok || !isHtml) return page;
  // Step 2: only words in the language the page is written in.
  const html = await page.text();
  const language = pageLanguage ?? pageLanguageOf(html);
  const words = saved.find((row) => row.language === language);
  const headers = new Headers(page.headers);
  if (words === undefined) return new Response(html, { status: page.status, headers });
  // Step 3: the page's text changes, so the old length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  return new Response(withPageSearchWords(html, words, siteNameIn(html)), {
    status: page.status,
    headers,
  });
}
