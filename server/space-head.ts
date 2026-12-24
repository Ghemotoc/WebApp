/**
 * Tells search engines whether a space's pages may be listed (GROWTH-4).
 *
 * Why it exists: Robert asked for fully public spaces to be found by search engines and AI
 * crawlers, and for private spaces and classes to stay out (GROWTH thread, 26 Nov 2026, 19:48
 * UTC: "Private spaces and classes are not indexable and uncrawlable. But fully public spaces can
 * be crawlable and indexable"). A space has two kinds of address: its own page at /spaces/<slug>
 * (and its tools below it), and its threads at /forums/space-<slug>/<number> (every space's forum
 * has the slug "space-<slug>", the forums_space_slug constraint). For each one this handler takes
 * index.html, asks space_search_head() whether the space is fully public (space_is_searchable():
 * an open space for 16 and over, live and not hidden by moderators), and adds noindex, in the page
 * and in an X-Robots-Tag header, when it isn't. A class, a space for under-16s, an unknown name and
 * a space the database can't answer for all stay out. The forums staff run (/forums/<slug>/...)
 * pass through unchanged: they are open to everyone.
 * Link previews (NEWLOOK-13b, board P04): the same answer carries the drawn card for the address,
 * which goes into og:image. A public space's page shows the space's card, its thread the thread's
 * card; a private space or class shows a card that names nothing (P07), never the space's name.
 * Since canvas Version 97 the space's card no longer draws its description: a fully public
 * space's own page carries it in <meta name="description">, og:description and
 * twitter:description instead, shortened to whole words; a public thread's page carries "<title>
 * Join the talk in <space> on <site>." (board P04), never a post's words.
 * Who calls it: functions/spaces/[[path]].ts and functions/forums/[[path]].ts on Cloudflare
 * Pages, and server/pages-functions-plugin.ts locally.
 * What it calls: the Supabase REST endpoint /rest/v1/rpc/space_search_head with the public anon
 * key, and injectIntoHead() in server/link-preview.ts.
 * A thread's sentence is in the language the link asks for, else the space owner's (S1-E18-35).
 * Never logged: the request, the visitor or any space's name (CLAUDE.md rule 12).
 */
import englishCards from '../src/locales/en/linkCards.json';
import romanianCards from '../src/locales/ro/linkCards.json';
import { shortenForDescription } from '../src/lib/story-statement.ts';
import {
  escapeHtml,
  injectIntoHead,
  injectIntoRoot,
  linkCardFrom,
  linkCardTags,
  siteNameOf,
  type DatabaseSettings,
  type LinkCard,
} from './link-preview.ts';
import {
  isAppPageLanguage,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import { readForPage } from './page-read.ts';
import { pageTextsIn } from './page-texts.ts';
import { previewLanguageFor } from './preview-language.ts';

/** A public thread's words for its page's description: its title, its space and their language. */
export interface SpaceHeadThread {
  title: string;
  spaceName: string;
  language: AppPageLanguage;
}

/**
 * What the database says about a space's address: may it be listed, its drawn card, and the
 * words for its og:description: a fully public space's own description on its pages, a public
 * thread's title and space on the thread's page (both null for any other space).
 */
export interface SpaceHead {
  indexable: boolean;
  card: LinkCard | null;
  /**
   * A private space's or class's picture that names nothing, in each language it is drawn in
   * (S1-E18-36); left out for a public space, whose card is in its owner's language.
   */
  cards?: Partial<Record<AppPageLanguage, LinkCard>>;
  description: string | null;
  thread: SpaceHeadThread | null;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface SpaceHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /**
   * What the database says about a space's page (threadNumber null) or one of its threads;
   * throws when the database can't answer.
   */
  findHead: (spaceSlug: string, threadNumber: number | null) => Promise<SpaceHead>;
}

/** A space's slug: lower-case letters and digits in words joined by hyphens, as in the database. */
const spaceSlugPattern = /^[a-z0-9]+(-[a-z0-9]+)*$/;

/** The addresses under /spaces/ that are not a space (the list itself and "Start a space"). */
const notASpace = new Set(['', 'new']);

/** A thread's number in its address: digits only, as the router reads them. */
const threadNumberPattern = /^[1-9][0-9]{0,15}$/;

/**
 * Reads the space a path belongs to.
 *
 * @param pathname - the request's path, for example "/spaces/cercul" or "/forums/space-cercul/12"
 * @returns the space's slug, or null for any other path (a staff forum, the spaces list)
 */
export function parseSpaceAddress(pathname: string): string | null {
  const parts = pathname.replace(/\/+$/, '').split('/');
  // parts[0] is the empty text before the first slash.
  if (parts[1] === 'spaces') {
    const slug = parts[2] ?? '';
    if (notASpace.has(slug)) return null;
    return spaceSlugPattern.test(slug) ? slug : null;
  }
  if (parts[1] === 'forums') {
    const forumSlug = parts[2] ?? '';
    if (!forumSlug.startsWith('space-')) return null;
    const slug = forumSlug.slice('space-'.length);
    return spaceSlugPattern.test(slug) ? slug : null;
  }
  return null;
}

/**
 * Reads a thread's number from a space forum's thread address (/forums/space-<slug>/<number>).
 *
 * @param pathname - the request's path
 * @returns the number, or null for any other address (the space's page, its forum, "new")
 */
export function parseThreadNumber(pathname: string): number | null {
  const parts = pathname.replace(/\/+$/, '').split('/');
  if (parts[1] !== 'forums' || parts.length !== 4) return null;
  const number = parts[3] ?? '';
  return threadNumberPattern.test(number) ? Number(number) : null;
}

/** The shape space_search_head() answers with. */
interface SpaceHeadRow {
  indexable?: boolean;
  card?: { path: string; alt: string } | null;
  // S1-E18-36: a database from before it leaves the cards by language out.
  cards?: Record<string, { path: string; alt: string }> | null;
  description?: string | null;
  thread?: { title?: unknown; space_name?: unknown; language?: unknown } | null;
}

/**
 * Asks the database whether a space may be listed, and for the address's drawn card.
 *
 * @param settings - the Supabase address and public anon key
 * @param spaceSlug - the space's slug
 * @param threadNumber - the thread's number, or null for the space's own pages
 * @returns indexable only for a fully public space, and the card (null while none is drawn)
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchSpaceHead(
  settings: DatabaseSettings,
  spaceSlug: string,
  threadNumber: number | null,
): Promise<SpaceHead> {
  // Step 1: call the public read through Supabase's REST endpoint, as a visitor (the anon key).
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/space_search_head`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ wanted_slug: spaceSlug, wanted_thread_number: threadNumber }),
    },
  );
  if (!response.ok) throw new Error(`space_search_head answered ${response.status}`);
  // Step 2: anything but a clear yes counts as no; the card is only ever a drawn picture.
  const row = (await response.json()) as SpaceHeadRow | null;
  return {
    indexable: row?.indexable === true,
    card: linkCardFrom(settings.supabaseUrl, row?.card),
    cards: cardsByLanguage(settings.supabaseUrl, row?.cards),
    description: typeof row?.description === 'string' ? row.description : null,
    thread: threadFrom(row?.thread),
  };
}

/**
 * Reads the no-name pictures by language from the database's answer (S1-E18-36).
 *
 * @param supabaseUrl - the project's address, where the pictures are
 * @param cards - the 'cards' part of space_search_head()'s answer
 * @returns one drawn picture for each language of the site that has one
 */
function cardsByLanguage(
  supabaseUrl: string,
  cards: SpaceHeadRow['cards'],
): Partial<Record<AppPageLanguage, LinkCard>> {
  const drawn: Partial<Record<AppPageLanguage, LinkCard>> = {};
  for (const [language, row] of Object.entries(cards ?? {})) {
    const card = linkCardFrom(supabaseUrl, row);
    if (isAppPageLanguage(language) && card !== null) drawn[language] = card;
  }
  return drawn;
}

/**
 * Reads a thread's words from the database's answer.
 *
 * @param thread - the 'thread' part of space_search_head()'s answer
 * @returns the words, or null when they are missing or not text
 */
function threadFrom(thread: SpaceHeadRow['thread']): SpaceHeadThread | null {
  if (typeof thread?.title !== 'string' || typeof thread.space_name !== 'string') return null;
  return {
    title: thread.title,
    spaceName: thread.space_name,
    language:
      typeof thread.language === 'string' && isAppPageLanguage(thread.language)
        ? thread.language
        : 'en',
  };
}

/**
 * Answers a request for a space's page or thread with the app's page: noindex when the space may
 * not be listed, and the drawn card's picture tags when there is one.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and ask about the space
 * @returns the page; with noindex for a space that isn't fully public, or when the database can't
 *   answer (staying out is the safe side for a class or a space for under-16s)
 */
export async function handleSpacePage(request: Request, host: SpaceHeadHost): Promise<Response> {
  // Step 1: the page itself; a staff forum or any other address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const pathname = url.pathname;
  const spaceSlug = parseSpaceAddress(pathname);
  if (spaceSlug === null || !page.ok) return page;
  // Step 2: ask about the space; an error counts as "not listed" with no card.
  let head: SpaceHead = { indexable: false, card: null, description: null, thread: null };
  let isStandIn = false;
  try {
    head = await host.findHead(spaceSlug, parseThreadNumber(pathname));
  } catch {
    isStandIn = true;
    console.warn('Space head: the database could not be reached; the page went out as noindex.');
  }
  if (!changesHead(head)) return page;
  // Step 3: the page with its tags. Its text changes, so the static file's length and version
  // tag no longer apply.
  const html = await page.text();
  const language = await previewLanguageFor(url, host, head.thread?.language ?? null);
  const tags = headTags(head, siteNameOf(html), language);
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  headers.delete('Content-Length');
  headers.delete('ETag');
  if (!head.indexable) headers.set('X-Robots-Tag', 'noindex');
  // Not kept, so the next visit asks the database again (page-read.ts).
  if (isStandIn) headers.set('Cache-Control', 'no-store');
  const withHead = injectIntoHead(html, null, tags.join('\n    '));
  return new Response(injectIntoRoot(withHead, threadHeadingHtml(head)), {
    status: page.status,
    headers,
  });
}

/**
 * A public thread's title as the first HTML's one <h1> (H1-1; Robert, 17 Dec 2026: search tools
 * reported pages with no H1). The thread page shows the same title as its <h1> (ThreadHeader).
 * Only for a fully public space: a class or a private space says noindex and shows nothing.
 *
 * @param head - what the database says about the address
 * @returns a <main> with the title as an <h1>, or an empty text
 */
export function threadHeadingHtml(head: SpaceHead): string {
  if (!head.indexable || head.thread === null) return '';
  const { title, language } = head.thread;
  return `<main lang="${language}"><h1>${escapeHtml(title)}</h1></main>`;
}

/**
 * Whether a space's page gets anything added to its head.
 *
 * @param head - what the database says about the address
 * @returns false for a listed page with no card and no description words
 */
function changesHead(head: SpaceHead): boolean {
  if (!head.indexable || head.card !== null) return true;
  return head.description !== null || head.thread !== null;
}

/**
 * The tags a space's page adds to its head: noindex for a space search engines may not list, the
 * drawn card's picture tags, and the description words (Version 97, board P04). A private space's or
 * class's picture is the one in the link's language when it is drawn (S1-E18-36).
 *
 * @param head - what the database says about the address
 * @param siteName - the product's name, from the page's <title>
 * @param language - the language of the site's own words
 * @returns the tags
 */
function headTags(head: SpaceHead, siteName: string, language: AppPageLanguage): string[] {
  const card = head.cards?.[language] ?? head.card;
  const tags = card === null ? [] : linkCardTags(card);
  if (!head.indexable) return ['<meta name="robots" content="noindex">', ...tags];
  if (head.thread !== null) {
    tags.push(...descriptionTags(threadDescription(head.thread, siteName, language)));
  } else if (head.description !== null) tags.push(...descriptionTags(head.description));
  return tags;
}

/**
 * A public thread's page description (board P04): "<title> Join the talk in <space> on <site>.",
 * in the language the link asks for, else the space owner's like the thread's card. A title with no closing mark gets a
 * full stop, so the two sentences stay apart.
 *
 * @param thread - the thread's title, space and language
 * @param siteName - the product's name
 * @param language - the sentence's language
 * @returns the description
 */
export function threadDescription(
  thread: SpaceHeadThread,
  siteName: string,
  language: AppPageLanguage = thread.language,
): string {
  const template = pageTextsIn(language, 'linkCards', {
    en: { pageDescription: englishCards.pageDescription },
    ro: { pageDescription: romanianCards.pageDescription },
  }).pageDescription.thread;
  const title = thread.title.trim();
  const closedTitle = /[.?!…]$/u.test(title) ? title : `${title}.`;
  return template
    .replace('{{title}}', closedTitle)
    .replace('{{space}}', thread.spaceName.trim())
    .replace('{{site}}', siteName);
}

/**
 * The description tags for a fully public space's own page (canvas Version 97): its description
 * on one line, cut at a whole word, for search engines and for the line under a shared link's card.
 *
 * @param description - the space's description as its owner wrote it
 * @returns the three tags, or none when the description is blank
 */
export function descriptionTags(description: string): string[] {
  const line = escapeHtml(shortenForDescription(description));
  if (line === '') return [];
  return [
    `<meta name="description" content="${line}">`,
    `<meta property="og:description" content="${line}">`,
    `<meta name="twitter:description" content="${line}">`,
  ];
}
