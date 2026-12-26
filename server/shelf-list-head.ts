/**
 * Search and share words for the named story lists, "/discover/all/<list>": Popular, New and
 * rising, Completed, the classics and the others a visitor may open (S1-E5-35, 26 Dec 2026).
 *
 * Why it exists: these pages went out as the bare app page, with the site's name as the title, no
 * heading and no canonical link, while the page numbers of the classics' list are a crawler's way
 * to every classic. Each now says what it is, in its language, before the app starts.
 * What it writes: the title, the sentence under it (discovery.json, "lists", the words the screen
 * shows), the canonical link and the links to the page in its other languages. A later part of a
 * list ("?page=3") names itself canonical and says its number in the title; an address with a
 * filter names the plain list. A member's own two lists (Following, Picked) go out unchanged.
 * Who calls it: functions/discover/all/[list].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the tag writers in server/website-head.ts and server/link-preview.ts, and
 * server/page-texts.ts for the words. It needs no database.
 * Never logged: the request or the visitor (CLAUDE.md rule 12).
 */
import { pageAddress, pageFromSearch } from '../src/lib/pageNumbers.ts';
import englishDiscovery from '../src/locales/en/discovery.json';
import romanianDiscovery from '../src/locales/ro/discovery.json';
import {
  appPageAddressOf,
  appPageAlternates,
  appPagePathIn,
  closedLanguageForward,
  openLanguagesFrom,
  type AppPageLanguage,
  type OpenLanguagesHost,
} from './app-page-language.ts';
import { injectIntoHead, injectIntoRoot, siteNameOf } from './link-preview.ts';
import { missingPageAnswer } from './missing-page.ts';
import { titleOfListPart } from './list-part-title.ts';
import { pageTextsIn } from './page-texts.ts';
import {
  documentTitleOf,
  visibleWordsHtml,
  websiteHeadTags,
  withLanguage,
  withMarkedTitle,
  type WebsiteHead,
} from './website-head.ts';

/** The lists a visitor may open. */
const visitorLists = [
  'popular',
  'rising',
  'shared',
  'updated',
  'new',
  'completed',
  'classics',
  'cookbooks',
] as const;

/** One of them. */
type VisitorList = (typeof visitorLists)[number];

/** The two lists made for one member: they hold nothing for a visitor. */
const memberLists: readonly string[] = ['following', 'picked'];

/** A named list's address: its name and its language. */
export interface ShelfListAddress {
  list: string;
  language: AppPageLanguage;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface ShelfListHeadHost extends OpenLanguagesHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
}

/**
 * Reads a named list's address from a path.
 *
 * @param pathname - the request's path ("/discover/all/classics", "/ro/discover/all/new")
 * @returns the list's name as written and the language, or null for any other path
 */
export function parseShelfListAddress(pathname: string): ShelfListAddress | null {
  const address = appPageAddressOf(pathname);
  const list = /^\/discover\/all\/([^/]+)\/?$/.exec(address?.path ?? '')?.[1];
  if (address === null || list === undefined) return null;
  return { list, language: address.language };
}

/** Whether a name is one of the lists a visitor may open. */
function isVisitorList(list: string): list is VisitorList {
  return (visitorLists as readonly string[]).includes(list);
}

/**
 * A named list's head.
 *
 * @param list - the list
 * @param language - the page's language
 * @param part - the part of the list the address names, 1 for the first
 * @returns the head, its words those of the screen
 */
export function shelfListHead(
  list: VisitorList,
  language: AppPageLanguage,
  part: number,
): WebsiteHead {
  const { lists } = pageTextsIn(language, 'discovery', {
    en: englishDiscovery,
    ro: romanianDiscovery,
  });
  const lead = lists[`${list}Lead`];
  const title = titleOfListPart(lists[list], part, language);
  return {
    title,
    tabTitle: title,
    description: lead,
    language,
    isHidden: false,
    homeExtras: null,
    visible: { heading: lists[list], paragraphs: [lead] },
  };
}

/**
 * Answers a request for a named list with the app's page and its head.
 *
 * @param request - the incoming GET request
 * @param host - how to read index.html and the open languages
 * @returns the page with its words; a 404 for a list that doesn't exist, a forward for a closed
 *   language; a member's own list, or an index.html that didn't load, goes out unchanged
 */
export async function handleShelfList(
  request: Request,
  host: ShelfListHeadHost,
): Promise<Response> {
  // Step 1: the page itself; anything but a list's address goes out as it is.
  const url = new URL(request.url);
  const address = parseShelfListAddress(url.pathname);
  const [page, openLanguages] = await Promise.all([host.fetchIndexHtml(), openLanguagesFrom(host)]);
  if (address === null || !page.ok || memberLists.includes(address.list)) return page;
  const forward = closedLanguageForward(url, openLanguages);
  if (forward !== null) return forward;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  if (!isVisitorList(address.list)) return missingPageAnswer(html, headers);
  // Step 2: the tags. Only the first part has the same stories' list in every language, so only
  // it names the other languages; a filtered address names the plain list.
  const siteName = siteNameOf(html);
  const part = pageFromSearch(url.searchParams) ?? 1;
  const head = shelfListHead(address.list, address.language, part);
  const path = `/discover/all/${address.list}`;
  const tags = websiteHeadTags(head, {
    url: `${url.origin}${pageAddress(appPagePathIn(head.language, path), part)}`,
    siteName,
    origin: url.origin,
    ...(part === 1 ? { alternates: appPageAlternates(url.origin, path, openLanguages) } : {}),
  });
  const titled = withMarkedTitle(
    withLanguage(html, head.language),
    documentTitleOf(head, siteName),
    siteName,
  );
  // Step 3: the heading and its sentence as real text in the first HTML (GROWTH-1).
  const changed = injectIntoHead(titled, null, tags);
  const withWords = injectIntoRoot(changed, visibleWordsHtml(head.visible, siteName));
  return new Response(withWords, { status: page.status, headers });
}
