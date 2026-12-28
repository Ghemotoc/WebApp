/**
 * Search and share words for one of the staff's forums ("/forums/feedback-swap") and for a thread in
 * it ("/forums/feedback-swap/12"): title, description, picture and canonical link (S1-E18-40).
 *
 * Why it exists: the list of forums and every public space had a link preview, but a single forum went
 * out as the bare app page. A chat app then showed no picture, title or line (DESIGN, 28 Dec 2026).
 * What it writes: a forum's own name and description, in the language the link asks for
 * ("?lang=sv"), else in English. A thread gets its title and the sentence that a public space's
 * thread has ("<title> Join the talk in <forum> on <site>."). A post's words and a member's name
 * never go in. The picture is the site's own card.
 * Who may see what: the database decides. forum_index() lists live forums only, and forum_thread()
 * answers nothing for a thread that a visitor may not open. Then the page goes out as it was.
 * Forums that belong to a space ("/forums/space-…") stay with server/space-head.ts.
 * Who calls it: functions/forums/[[path]].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/forum_index, forum_thread and
 * website_link_card with the public anon key, and the tag writers in server/website-head.ts.
 * Never logged: the request, the visitor or a thread's title.
 */
import englishForums from '../src/locales/en/forums.json';
import romanianForums from '../src/locales/ro/forums.json';
import { searchTitleExtras } from '../src/lib/searchTitleWords.ts';
import type { AppPageLanguage, OpenLanguagesHost } from './app-page-language.ts';
import {
  injectIntoHead,
  injectIntoRoot,
  siteNameOf,
  type DatabaseSettings,
  type LinkCard,
} from './link-preview.ts';
import { readForPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';
import { previewLanguageFor, withLanguageInSharedAddress } from './preview-language.ts';
import { threadDescription } from './space-head.ts';
import {
  documentTitleOf,
  visibleWordsHtml,
  websiteHeadTags,
  websiteLinkCardOrNull,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';

/** A forum's address, with the thread's number on a thread's page. */
export interface ForumAddress {
  forumSlug: string;
  threadNumber: number | null;
}

/** What a visitor may know about the address: the forum's words and the thread's title. */
export interface ForumHead {
  name: string;
  /** Staff's line under the forum's name; empty when it has none. */
  description: string;
  /** The thread's title on a thread's page; null on the forum's own page. */
  threadTitle: string | null;
  card: LinkCard | null;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface ForumHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The forum's words in one language; null when a visitor may not open the address. */
  findHead: (address: ForumAddress, language: AppPageLanguage) => Promise<ForumHead | null>;
}

/** A forum's slug: lower-case letters and digits in words joined by hyphens, as in the database. */
const forumSlugPattern = /^[a-z0-9]+(-[a-z0-9]+)*$/;

/** A thread's number in its address: digits only, as the router reads them. */
const threadNumberPattern = /^[1-9][0-9]{0,15}$/;

/** The addresses under /forums/ that are pages of their own, not a forum (src/app/router.tsx). */
const notAForum: ReadonlySet<string> = new Set(['new', 'search']);

/**
 * Reads a forum's or a thread's address.
 *
 * @param pathname - the request's path, for example "/forums/feedback-swap/12"
 * @returns the forum's slug and the thread's number, or null for any other page: the list of
 *   forums, a space's forum, "Start a thread" and the search
 */
export function parseForumAddress(pathname: string): ForumAddress | null {
  const [, start, forumSlug = '', thread, ...rest] = pathname.replace(/\/+$/, '').split('/');
  if (start !== 'forums' || rest.length > 0) return null;
  // Step 1: the forum. A space's forum has the slug "space-<slug>" and its own rules.
  const isForum = forumSlugPattern.test(forumSlug) && !notAForum.has(forumSlug);
  if (!isForum || forumSlug.startsWith('space-')) return null;
  // Step 2: the thread, when the address names one.
  if (thread === undefined) return { forumSlug, threadNumber: null };
  return threadNumberPattern.test(thread) ? { forumSlug, threadNumber: Number(thread) } : null;
}

/** The part of a forum_index() row this file reads. */
interface ForumRow {
  slug?: unknown;
  name?: unknown;
  description?: unknown;
}

/** The part of forum_thread()'s answer this file reads. */
interface ThreadAnswer {
  thread?: { title?: unknown; forum_slug?: unknown } | null;
}

/**
 * Calls one public database function as a visitor (the anon key).
 *
 * @param settings - the Supabase address and public anon key
 * @param name - the function's name
 * @param body - its arguments
 * @returns the function's answer, parsed
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function callAsVisitor(
  settings: DatabaseSettings,
  name: string,
  body: Record<string, unknown>,
): Promise<unknown> {
  const response = await readForPage(settings, `${settings.supabaseUrl}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${name} answered ${response.status}`);
  return response.json();
}

/**
 * Reads a thread's title, as a visitor may see it.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the thread's address
 * @returns the title; null when a visitor may not open the thread or it is in another forum
 * Errors: throws when the database can't answer.
 */
async function fetchThreadTitle(
  settings: DatabaseSettings,
  address: ForumAddress,
): Promise<string | null> {
  const answer = (await callAsVisitor(settings, 'forum_thread', {
    thread_number: address.threadNumber,
  })) as ThreadAnswer | null;
  const thread = answer?.thread;
  if (thread?.forum_slug !== address.forumSlug) return null;
  return typeof thread.title === 'string' ? thread.title : null;
}

/**
 * Reads what a forum's or thread's head needs.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the forum and, on a thread's page, the thread's number
 * @param language - the language of the forum's words and of the picture
 * @returns the head; null when a visitor may not open the address
 * Errors: throws when the database can't answer.
 */
export async function fetchForumHead(
  settings: DatabaseSettings,
  address: ForumAddress,
  language: AppPageLanguage,
): Promise<ForumHead | null> {
  // Step 1: all reads at once, so a thread's page takes no longer than a forum's.
  const [rows, threadTitle, card] = await Promise.all([
    callAsVisitor(settings, 'forum_index', { language_code: language }),
    address.threadNumber === null ? null : fetchThreadTitle(settings, address),
    websiteLinkCardOrNull(settings, { kind: 'home_page', place: null }, language),
  ]);
  // Step 2: the forum among the live ones.
  const forums = Array.isArray(rows) ? (rows as ForumRow[]) : [];
  const forum = forums.find((row) => row.slug === address.forumSlug);
  if (typeof forum?.name !== 'string') return null;
  // Step 3: a thread nobody may open has no words of its own, so the page says nothing about it.
  if (address.threadNumber !== null && threadTitle === null) return null;
  const description = typeof forum.description === 'string' ? forum.description.trim() : '';
  return { name: forum.name, description, threadTitle, card };
}

/**
 * The words of the page's head.
 *
 * @param head - the forum's words and the thread's title
 * @param siteName - the site's name from index.html
 * @param language - the language of the site's own words
 * @returns the title, description, picture and the heading for the first HTML
 */
export function forumWebsiteHead(
  head: ForumHead,
  siteName: string,
  language: AppPageLanguage,
): WebsiteHead {
  // A forum with no line of its own takes the one of the list of forums.
  const forums = pageTextsIn(language, 'forums', { en: englishForums, ro: romanianForums });
  const forumLine = head.description === '' ? forums.intro : head.description;
  const title = head.threadTitle ?? head.name;
  const thread = { title, spaceName: head.name, language };
  const description =
    head.threadTitle === null ? forumLine : threadDescription(thread, siteName, language);
  return {
    title,
    tabTitle: title,
    description: description.replaceAll('{{productName}}', siteName),
    language,
    isHidden: false,
    homeExtras: null,
    // The heading is the title that the screen shows; a thread's line is only for the preview.
    visible: { heading: title, paragraphs: head.threadTitle === null ? [forumLine] : [] },
    card: head.card,
  };
}

/**
 * Answers a request for a forum or a thread in it with the app's page and its head tags.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html, the open languages and the forum
 * @returns the page with its tags; unchanged for any other address, for one that a visitor may not
 *   open and when the database can't answer (the page itself must always load)
 */
export async function handleForumPage(request: Request, host: ForumHeadHost): Promise<Response> {
  // Step 1: the page itself; any other address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const address = parseForumAddress(url.pathname);
  if (address === null || !page.ok) return page;
  // Step 2: the forum's words in the link's language.
  const language = await previewLanguageFor(url, host, null);
  let head: ForumHead | null = null;
  try {
    head = await host.findHead(address, language);
  } catch {
    console.warn('Forum head: the database could not be reached; the page went out unchanged.');
  }
  if (head === null) return page;
  // Step 3: the tags. The canonical address carries no query (no tracking codes, S1-E4-05).
  const html = await page.text();
  const siteName = siteNameOf(html);
  const website = forumWebsiteHead(head, siteName, language);
  const thread = address.threadNumber === null ? '' : `/${address.threadNumber}`;
  const canonicalUrl = `${url.origin}/forums/${address.forumSlug}${thread}`;
  const plainTags = websiteHeadTags(website, { url: canonicalUrl, siteName, origin: url.origin });
  const tags = withLanguageInSharedAddress(plainTags, url, language);
  // Step 4: the title, the tags and the heading as real text. The page's text changes, so the
  // static file's length and version tag no longer apply.
  const extras = head.threadTitle === null ? searchTitleExtras('forums', language) : [];
  const title = documentTitleOf(website, siteName, extras);
  const titled = withMarkedTitle(withLanguage(html, language), title, siteName);
  const withWords = injectIntoRoot(
    injectIntoHead(titled, null, tags),
    visibleWordsHtml(website.visible, siteName),
  );
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.delete('Content-Length');
  headers.delete('ETag');
  return new Response(withWords, { status: page.status, headers });
}
