/**
 * Search and share words for a series page at /series/<slug> (bundle FOOTER-SEO-1, part 2; the
 * SEO thread's copy, approved by Robert on 19 Dec 2026).
 *
 * Why it exists: a series page went out as the bare app page, the product's name as its only title
 * and no description. This handler asks public_series() what a visitor who isn't logged in may
 * see, and writes "<series>: a series by <writer>, free online" (shorter when that runs past 60
 * characters), the description with the number of books, a canonical link and the series' name and
 * books as real text. A series that isn't there, or that a visitor may not see (hidden by its
 * writer or by moderators, or with no book a visitor may read), gets noindex.
 * The writer is named by pen name, else @username, never a real name (Robert, 11 Dec 2026).
 * Who calls it: functions/series/[[path]].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/public_series with the public anon key,
 * src/lib/pageHeadWords.ts and server/plain-page-head.ts. If the database can't be reached, the
 * page goes out unchanged.
 * Language (S1-E18-35): English, or the language the link asks for (server/preview-language.ts).
 * Never logged: the request, the visitor or any series text (CLAUDE.md rule 12).
 */
import { seriesPageHeadWords } from '../src/lib/pageHeadWords';
import type { AppPageLanguage, OpenLanguagesHost } from './app-page-language.ts';
import type { DatabaseSettings } from './link-preview.ts';
import { readForPage, standInPage } from './page-read.ts';
import {
  pageNotIndexed,
  pageWithHead,
  readIndexPage,
  type PlainPageHead,
} from './plain-page-head.ts';
import { previewLanguageFor } from './preview-language.ts';

/** What a series' head needs: its name, its writer and the titles of the books a visitor sees. */
export interface SeriesHeadFacts {
  seriesName: string;
  /** The pen name, else "@username". */
  writerName: string;
  bookTitles: string[];
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface SeriesHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The facts for a series, or null when visitors may not see it. */
  findHead: (seriesSlug: string) => Promise<SeriesHeadFacts | null>;
}

/** A series slug: lower-case letters, digits and hyphens, as create_series() makes them. */
const seriesSlugPattern = /^[a-z0-9][a-z0-9-]{0,99}$/;

/**
 * Reads a series address from a path.
 *
 * @param pathname - the request's path, for example "/series/the-salt-mine"
 * @returns the series' slug, or null for any other path
 */
export function parseSeriesAddress(pathname: string): string | null {
  const parts = pathname.replace(/\/+$/, '').split('/');
  // parts[0] is the empty text before the first slash; parts[1] must be "series".
  if (parts.length !== 3 || parts[1] !== 'series') return null;
  const slug = parts[2] ?? '';
  return seriesSlugPattern.test(slug) ? slug : null;
}

/** The parts of public_series()'s answer this file reads. */
interface PublicSeriesRow {
  outcome?: string;
  series?: { name?: string };
  writer?: { handle?: string; penName?: string | null } | null;
  books?: { title?: string }[];
}

/**
 * Asks the database what a visitor may see of a series.
 *
 * @param settings - the Supabase address and public anon key
 * @param seriesSlug - the series' slug
 * @returns the facts, or null when the series isn't there for visitors
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchSeriesHead(
  settings: DatabaseSettings,
  seriesSlug: string,
): Promise<SeriesHeadFacts | null> {
  // Step 1: the same read the series page makes, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/public_series`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ series_slug: seriesSlug }),
    },
  );
  if (!response.ok) throw new Error(`public_series answered ${response.status}`);
  // Step 2: "not_found" (or a series with no name or no books) has no head.
  const row = (await response.json()) as PublicSeriesRow | null;
  return seriesFactsFrom(row);
}

/**
 * Turns public_series()'s answer into the head's facts.
 *
 * @param row - the answer
 * @returns the facts, or null when the answer names no series a visitor may see
 */
export function seriesFactsFrom(row: PublicSeriesRow | null): SeriesHeadFacts | null {
  if (row === null || row.outcome !== 'ok') return null;
  const seriesName = row.series?.name ?? '';
  const bookTitles = bookTitlesOf(row.books);
  if (seriesName === '' || bookTitles.length === 0) return null;
  return { seriesName, writerName: writerNameOf(row.writer), bookTitles };
}

/**
 * The books' titles in order, leaving out any without one.
 *
 * @param books - public_series()'s books
 * @returns the titles
 */
function bookTitlesOf(books: PublicSeriesRow['books']): string[] {
  return (books ?? []).map((book) => book.title ?? '').filter((title) => title !== '');
}

/**
 * The writer's name as visitors see it: the pen name when there is one, else the username with
 * its "@" (never a real name: Robert, 11 Dec 2026).
 *
 * @param writer - public_series()'s writer
 * @returns the name
 */
function writerNameOf(writer: PublicSeriesRow['writer']): string {
  const penName = writer?.penName?.trim() ?? '';
  if (penName !== '') return penName;
  return `@${writer?.handle ?? ''}`;
}

/**
 * A series' head.
 *
 * @param facts - the series' name, writer and books
 * @param language - the words' language; English at the plain address (LANG-1)
 * @returns the head
 */
export function seriesHead(
  facts: SeriesHeadFacts,
  language: AppPageLanguage = 'en',
): PlainPageHead {
  const words = seriesPageHeadWords(language, {
    seriesTitle: facts.seriesName,
    author: facts.writerName,
    bookCount: facts.bookTitles.length,
  });
  return {
    title: words.title,
    description: words.description,
    language,
    robots: 'index',
    // The books' titles in order, as the page lists them.
    visible: { heading: words.heading, paragraphs: [words.description, ...facts.bookTitles] },
  };
}

/**
 * Answers a request for /series/<slug> with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the series
 * @returns the page with its head, noindex when visitors may not see the series, and unchanged
 *   when the database can't be reached
 */
export async function handleSeriesPage(request: Request, host: SeriesHeadHost): Promise<Response> {
  // Step 1: the page itself; anything but a series address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const slug = parseSeriesAddress(url.pathname);
  if (slug === null) return page;
  const read = await readIndexPage(page);
  if (read === null) return page;
  const answer = { status: page.status, headers: page.headers };
  // Step 2: the facts; a database that can't be reached leaves the page as it is.
  let facts: SeriesHeadFacts | null;
  try {
    facts = await host.findHead(slug);
  } catch {
    console.warn('Series head: the database could not be reached; the page went out unchanged.');
    return standInPage(read.html, answer.status, answer.headers);
  }
  // Step 3: no series for visitors: not indexable; otherwise the head.
  if (facts === null) return pageNotIndexed(read.html, answer);
  const language = await previewLanguageFor(url, host, null);
  return pageWithHead(read.html, seriesHead(facts, language), {
    ...answer,
    canonicalUrl: `${url.origin}/series/${slug}`,
    openedUrl: url,
    siteName: read.siteName,
  });
}
