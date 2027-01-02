/**
 * Sends the first screen's answers along with the page (SPEED-2; Robert, 22 Dec 2026: "The site is
 * very slow").
 *
 * Why: the browser used to get an empty page, download the app, and only then ask the database for
 * the words and stories to show: on the live site that was three trips after another, 2 to 4
 * seconds before the first words. This server knows from the address what the app will ask, so it
 * asks the same questions while it builds the page, all at once, and writes the answers into it.
 * How:
 * 1. startDataFor() begins every read the page's first screen makes (startReadsFor()).
 * 2. The page's own head handler (server/website-head.ts and the like) runs beside them, with
 *    `settings` whose fetch shares those reads: a question asked twice is sent once.
 * 3. intoPage() sends the page at once, all but its last lines, so the browser shows the start-up
 *    placeholder and downloads the app meanwhile. The answers follow in a <script
 *    type="application/json"> element at the end of <body>, which src/lib/startData.ts reads. The
 *    app's own script starts only when the whole page is in, so it always finds them. The last
 *    lines never wait long: a late answer is left out and the browser asks for it itself, as before.
 *    (S1-E4-12, 23 Dec 2026: the whole page used to wait, up to 0.6 seconds, and on the live site
 *    Read's two shelves were always later than that, so Read got slower instead of quicker.)
 * Who gets them: only a browser opening a page, never a robot, and nobody for a minute after the
 * database was slow (start-data-gate.ts). Everyone else gets the same page without the answers.
 * The page's links (S1-E5-35, 26 Dec 2026): the last lines also hold the links the screen shows, as
 * plain HTML, for everyone (server/page-links.ts). A crawler never runs the app, so without them it
 * found no way from the home page to a story. For a robot only the reads of its links are made, and
 * their answers are kept for the next robot (crawler-list-cache.ts).
 * Security: every read is made as a visitor, with the public key and the visitor's own signed
 * country, so row-level security answers exactly what this visitor's browser would get. The page
 * then holds this visitor's country, so it is marked private and no shared cache may keep it.
 * Nothing is logged about the visitor (CLAUDE.md rule 12).
 * When a screen's first reads change: change startReadsFor() too. A read that no longer matches
 * does no harm (the browser asks for it), and e2e/start-data.spec.ts says which one it is.
 * Who calls it: the page functions in functions/ (through cloudflareStartData()) and
 * server/pages-functions-plugin.ts locally.
 * What it calls: the database's REST endpoint, start-data-gate.ts, crawler-list-cache.ts,
 * link-reads.ts, page-links.ts, signup-context.ts and signup-ip.ts.
 */
import { classicsLanguageFrom } from '../src/features/discovery/lib/classicsLanguage.ts';
import { namesReadOf, parseCharacterNamesPath } from '../src/lib/characterNames.ts';
import { parsePromptsPath, promptsReadOf } from '../src/lib/promptLibrary.ts';
import { firstVisitLanguageOf } from '../src/lib/browser-language.ts';
import { landingPageArguments } from '../src/lib/landingPageRead.ts';
import { pageFromSearch, storiesBefore, storiesPerPage } from '../src/lib/pageNumbers.ts';
import {
  START_DATA_ELEMENT_ID,
  startRequestKey,
  type StartCountry,
  type StartData,
} from '../src/lib/startDataFormat.ts';
import { longShelfRows, shelfRows, storyListQuestion } from '../src/lib/storyListQuestion.ts';
import { PAGE_LANGUAGE_PARAMETER } from '../src/lib/linkLanguage.ts';
import { pageLanguageOf, pathWithoutPlace, plainAddressLanguage } from '../src/lib/websitePlace.ts';
import {
  interfaceLanguages,
  isInterfaceLanguage,
  type InterfaceLanguage,
} from '../src/schemas/interfaceLanguages.ts';

import { crawlerListFetch } from './crawler-list-cache.ts';
import type { DatabaseSettings } from './link-preview.ts';
import { ownLinkReads, profileReadAfter } from './link-reads.ts';
import { linkedPageOf, pageLinks, pageLinksHtml, type LinkedPage } from './page-links.ts';
import { pageReadLimit, readForPage } from './page-read.ts';
import { countryOfConnection, signupContextOf } from './signup-context.ts';
import { makeSignupIpToken } from './signup-ip.ts';
import { noteReadsAhead, readAheadFor } from './start-data-gate.ts';

/**
 * The longest the page's last lines wait for these reads, counted from its request. A shelf takes
 * 0.6 to 1.2 seconds on the live site. It was one second, and a row that missed it by a moment was
 * asked for again by the browser and came more than a second later (S1-E4-14).
 */
const LONGEST_WAIT_MILLISECONDS = 1500;

/**
 * The same for a robot: it shows nobody a page, so it can wait for a slow list, and a page without
 * its links would send it nowhere (S1-E5-35).
 */
const LONGEST_ROBOT_WAIT_MILLISECONDS = 5000;

/**
 * A robot's answer that took longer than this is used, but counts as late (start-data-gate.ts): a
 * robot waits so long that a slow database would otherwise pass for a quick one.
 */
const LATE_FOR_ROBOT_MILLISECONDS = 3000;

/** One read of the first screen: a database function with its arguments, or a table's address. */
interface StartRead {
  /** For example "rpc/browse_stories" or "feature_flags?select=key,is_enabled". */
  target: string;
  /** The function's arguments; left out for a table. */
  body?: Record<string, unknown>;
  /** True when a member gets the same answer as a visitor. */
  isForEveryone?: boolean;
  /**
   * The Popular row's country, added as `popular_in` only when it is one of the countries with
   * members, as the app does (usePopularIn.ts); the database refuses any other country.
   */
  popularIn?: string;
  /**
   * True for a public shelf, which the app reads again in every language when the page's language
   * holds fewer than five stories (S1-E5-24; src/features/discovery/lib/shelfMinimum.ts).
   */
  fillsUp?: boolean;
}

/** What a page's reads depend on. */
interface StartPage {
  /** The path without its language ("/ro/help" is "/help"). */
  path: string;
  language: string;
  /** The visitor's country, two capital letters, or null when it isn't known. */
  country: string | null;
  /**
   * The part of a story list the address asks for (src/lib/pageNumbers.ts), 1 when left out; null
   * while a filter narrows the list, whose stories the app then reads itself.
   */
  listPage?: number | null;
}

/** What the server that runs this knows. */
export interface StartDataHost {
  supabaseUrl: string;
  anonKey: string;
  /** request.cf?.country on Cloudflare, or the local fake country. */
  cloudflareCountry?: string;
  /** request.cf?.regionCode, or the local fake region (REGION-1). */
  cloudflareRegionCode?: string | null;
  /** SIGNUP_CONTEXT_SECRET: signs the visitor's country; without it no country is sent. */
  signingSecret?: string;
  /** IP_SCRAMBLE_SECRET, for the sign-up's scrambled address (server/signup-ip.ts). */
  scrambleSecret?: string;
}

/** The two things a page function does with the reads. */
export interface StartDataRun {
  /** The database's address, with a fetch that shares the reads already under way. */
  settings: DatabaseSettings;
  /** Writes the answers into the page once it is built. */
  intoPage: (answer: Promise<Response>) => Promise<Response>;
}

/**
 * A list of stories as the shelves ask for it (src/features/discovery/api/storyLists.ts).
 *
 * @param wanted - the list and its filters
 * @param rowSize - how many stories; a lower row of Read, Home or Classics asks for more (S1-E20-05)
 * @returns the read
 */
function shelf(wanted: Record<string, unknown>, rowSize: number = shelfRows): StartRead {
  return { target: 'rpc/browse_stories', body: { ...wanted, page_size: rowSize, page_offset: 0 } };
}

/** A public shelf in the page's language, which fills up with other languages (S1-E5-24). */
function publicShelf(listKind: string, language: string, rowSize: number = shelfRows): StartRead {
  return { ...shelf({ list_kind: listKind, language }, rowSize), fillsUp: true };
}

/** The fewest stories a public shelf shows, as in src/features/discovery/lib/shelfMinimum.ts. */
const SHELF_MINIMUM = 5;

/**
 * The second read of a public shelf that holds too few stories: every language, the page's first.
 *
 * @param read - the first read, with its arguments worked out
 * @param data - the answers so far, this read's own among them
 * @returns the second read, or null when the row is full enough or the first read failed
 */
function fillingRead(read: StartRead, data: StartData): StartRead | null {
  if (read.fillsUp !== true || read.body === undefined) return null;
  const { language, ...wanted } = read.body;
  const key = startRequestKey(`https://site/rest/v1/${read.target}`, JSON.stringify(read.body));
  const page = data.visitors[key] as { total?: number } | undefined;
  if (typeof page?.total !== 'number' || page.total >= SHELF_MINIMUM) return null;
  return { target: read.target, body: { ...wanted, languages_first: language } };
}

/**
 * The second read of a member's story, for a robot: may search engines list the writer's profile?
 *
 * @param read - the first read
 * @param data - the answers so far, this read's own among them
 * @returns the second read, or null when there is nothing to ask
 */
function profileRead(read: StartRead, data: StartData): StartRead | null {
  const key = startRequestKey(`https://site/rest/v1/${read.target}`, JSON.stringify(read.body));
  return profileReadAfter(read.target, data.visitors[key]);
}

/** The live website content of one kind (src/features/website/api/websiteContentStore.ts). */
function websiteContent(kind: string, page: StartPage): StartRead {
  return {
    target: 'rpc/website_content',
    // A visitor with no known country asks without one, so the argument is left out too.
    body: {
      wanted_kind: kind,
      ...(page.country === null ? {} : { visitor_country: page.country }),
      wanted_language: page.language,
    },
    isForEveryone: true,
  };
}

/** The reads every page's frame makes: its texts, logo, switches, languages and the two strips. */
function frameReads(page: StartPage): StartRead[] {
  return [
    {
      target: 'rpc/published_interface_text',
      body: { wanted_locale: page.language },
      isForEveryone: true,
    },
    { target: 'rpc/brand_assets_published', body: {}, isForEveryone: true },
    {
      target: 'languages?select=code&is_interface=eq.true&status=eq.open',
      isForEveryone: true,
    },
    { target: 'feature_flags?select=key,is_enabled' },
    { target: 'feature_flags?select=is_enabled&key=eq.maintenance_mode' },
    websiteContent('notice', page),
    // The offer strip above the page (PLANS-1): without it here, it came late and pushed the page down.
    { target: 'rpc/offer_banner_now', body: { wanted_language: page.language } },
  ];
}

/** The markets and their languages, which the frame of every website page waits for. */
const websitePlaces: StartRead = { target: 'rpc/website_places', body: {}, isForEveryone: true };

/** The countries of the Popular row's drop-down. */
const countriesWithMembers: StartRead = {
  target: 'rpc/popular_in_countries_with_members',
  body: {},
};

/** The categories in the order the screens show them (useStoryCategories). */
const categoriesInOrder: StartRead = {
  target: 'categories?select=slug,position&order=position.asc',
};

/** Staff's own search words, read by Read, Together and the help centre (SEO-META-1). */
const searchWords: StartRead = { target: 'rpc/public_page_search_overrides', body: {} };

/** The public home page (WebsiteHomePage). */
function homeReads(page: StartPage): StartRead[] {
  return [
    websitePlaces,
    websiteContent('home_page', page),
    websiteContent('question', page),
    { target: 'rpc/landing_passage', body: { wanted_language: page.language } },
    { target: 'rpc/writing_right_now', body: {} },
    { target: 'rpc/landing_classics_count', body: {} },
    { target: 'rpc/home_comment_card', body: {} },
    categoriesInOrder,
    publicShelf('trending', page.language),
    // The row under Trending, which leaves out what Trending shows.
    publicShelf('completed', page.language, longShelfRows),
    shelf({ list_kind: 'classics', languages_first: page.language }),
  ];
}

/** A landing page (LandingPageScreen); About us also shows a wall of covers and its numbers. */
function landingReads(slug: string, language: string): StartRead[] {
  const reads: StartRead[] = [
    websitePlaces,
    { target: 'rpc/landing_page', body: landingPageArguments(slug, language) },
    { target: 'rpc/landing_classics_count', body: {} },
  ];
  if (slug === 'about') {
    reads.push({ target: 'rpc/about_cover_wall', body: {} });
    reads.push({ target: 'rpc/about_page_numbers', body: {} });
  }
  return reads;
}

/** The help centre (HelpCentrePage) and one help page (HelpPageView). */
function helpReads(page: StartPage): StartRead[] {
  return [
    websitePlaces,
    searchWords,
    websiteContent('help_page', page),
    websiteContent('question', page),
  ];
}

/**
 * One writing guide (GuidePage), at /guides/<area>/<guide> (S1-E5-46): the guide, every guide's
 * card, and the areas and authors it names. "authors" is never an area's address. The page is
 * private and never cached, so a guide staff change shows its new words at the next visit.
 *
 * @param path - the path without its language
 * @param page - the language and country
 * @returns the reads, or null when the address isn't one guide
 */
function guideReads(path: string, page: StartPage): StartRead[] | null {
  const [, area, guide] = /^\/guides\/([^/]+)\/([^/]+)$/.exec(path) ?? [];
  if (area === undefined || guide === undefined || area === 'authors') return null;
  // The database functions take the same arguments, in the same order, as the app sends them.
  const visitor = page.country === null ? {} : { visitor_country: page.country };
  const byLanguage = { ...visitor, wanted_language: page.language };
  return [
    websitePlaces,
    {
      target: 'rpc/guide_by_address',
      body: { guide_address: guide, ...byLanguage },
      isForEveryone: true,
    },
    { target: 'rpc/guide_cards', body: byLanguage, isForEveryone: true },
    websiteContent('guide_area', page),
    websiteContent('guide_author', page),
  ];
}

/** Read (DiscoverPage). */
function discoverReads(page: StartPage): StartRead[] {
  return [
    searchWords,
    { target: 'settings?select=key,value&is_public=eq.true' },
    { target: 'rpc/featured_stories_now', body: {} },
    { target: 'rpc/writers_to_follow_now', body: {} },
    // The Popular row waits for these countries before it can ask for its stories.
    countriesWithMembers,
    // The ad place after the first row, asked for as soon as that row shows.
    { target: 'rpc/page_ads', body: { page_key: 'discover', context: {} } },
    // The genre rows, whose pages the first HTML links to (S1-E5-35).
    categoriesInOrder,
    // The first row (S1-E4-14), for the reader's own country when it has members.
    {
      ...publicShelf('popular', page.language),
      ...(page.country === null ? {} : { popularIn: page.country }),
    },
    // The classics count in the lead line, and the second row (lib/shelfOrder.ts).
    shelf({ list_kind: 'classics', languages_first: page.language }, longShelfRows),
  ];
}

/**
 * Classics (ClassicsPage): its passage, its ad place, the count in the line and its four shelves.
 * The page opens on Romanian or on English classics, never on another language's, so a Swedish
 * visitor's shelves are asked for in English (S1-E20-12). The lower three shelves leave out the
 * books above them and ask for more (ClassicsShelves.tsx).
 */
function classicsReads(page: StartPage): StartRead[] {
  // The chip the page opens on. One named in the address (?language=world) is asked by the browser.
  const language = classicsLanguageFrom(null, page.language);
  return [
    { target: 'rpc/landing_passage', body: { wanted_language: language } },
    { target: 'rpc/page_ads', body: { page_key: 'classics', context: { language } } },
    { target: 'rpc/landing_classics_count', body: {} },
    shelf({ list_kind: 'classics', language }),
    shelf({ list_kind: 'classics', category_slug: 'poetry', language }, longShelfRows),
    shelf({ list_kind: 'classics', category_slug: 'plays', language }, longShelfRows),
    shelf(
      { list_kind: 'classics', completion: 'completed', language, story_length: 'short' },
      longShelfRows,
    ),
  ];
}

/** Together (ForumsPage). */
function forumsReads(page: StartPage): StartRead[] {
  const spaces = { skip: 0, how_many: 12, sort: 'latest' };
  return [
    searchWords,
    { target: 'rpc/forum_index', body: { language_code: page.language } },
    // Shown while the forums are young (S1-E20-03); a busy page leaves the answer unused.
    { target: 'rpc/forum_newest_threads', body: { language_code: page.language } },
    { target: 'rpc/space_list', body: spaces },
    { target: 'rpc/space_list', body: { ...spaces, joined: true } },
    { target: 'rpc/page_ads', body: { page_key: 'forums', context: {} } },
  ];
}

/**
 * The writing prompts (S1-E11-129): the library, a kind or a topic, one prompt, or the earlier
 * weekly ones. The screen asks the same question, so the prompt on the card is the one in the
 * first HTML.
 *
 * @param path - the path without its language
 * @param page - the page's language
 * @returns the page's read, or null for any other address
 */
function promptsReads(path: string, page: StartPage): StartRead[] | null {
  const place = parsePromptsPath(path);
  return place === null ? null : [promptsReadOf(place, page.language)];
}

/** The named lists a visitor may open (discoverListKinds, without a member's own two). */
const visitorLists = ['popular', 'rising', 'shared', 'updated', 'new', 'completed', 'classics'];

/**
 * A tag or a category as the address spells it, "%20" read as a space.
 *
 * @param name - the last part of the address
 * @returns the name; the text as it is when it can't be read, which names no list
 */
function decodedName(name: string): string {
  try {
    return decodeURIComponent(name);
  } catch {
    return name;
  }
}

/** The list an address names, with the one filter a genre's or a mood's address fixes. */
interface NamedList {
  kind: string;
  key?: string;
  filter?: Record<string, string>;
}

/**
 * The list a page's address names, as StoryListPage reads it.
 *
 * @param path - the path without its language ("/discover/c/poetry")
 * @returns the list, its key and its filter; null for an address that is no list of this kind
 */
function listWanted(path: string): NamedList | null {
  const [, area, name] = /^\/discover\/(all|c|g|m|t)\/([^/]+)$/.exec(path) ?? [];
  if (name === undefined) return null;
  if (area === 'all') {
    if (name !== 'cookbooks' && !visitorLists.includes(name)) return null;
    return { kind: name };
  }
  const others: Record<string, NamedList | undefined> = {
    c: { kind: 'category', key: decodedName(name) },
    t: { kind: 'tag', key: decodedName(name) },
    // A genre's or a mood's page is the popular list with that one filter.
    g: { kind: 'popular', filter: { genre_slug: name } },
    m: { kind: 'popular', filter: { mood_slug: name } },
  };
  return others[area ?? ''] ?? null;
}

/**
 * A story list (StoryListPage): the part of it the address asks for (S1-E5-35), in the words the
 * screen uses too (S1-E5-39), so a page number shows the same stories in both.
 *
 * @param path - the path without its language
 * @param page - the language, the country and the part of the list
 * @returns the list's reads; null for any other address, and while a filter narrows the list
 */
function listReads(path: string, page: StartPage): StartRead[] | null {
  const wanted = listWanted(path);
  const { listPage = 1 } = page;
  if (wanted === null || listPage === null) return null;
  // A visitor reads the page's language. A member's own languages and a sort picked in the tab are
  // not known here: then the app asks for its list itself.
  const visitor = { languages: [page.language], isDefault: true, interfaceLanguage: page.language };
  const asked = { kind: wanted.kind, key: wanted.key ?? null, languageCode: null, sortOrder: null };
  const part = { pageSize: storiesPerPage, offset: storiesBefore(listPage) };
  const body = { ...storyListQuestion(asked, visitor, part), ...wanted.filter };
  const list: StartRead = { target: 'rpc/browse_stories', body };
  if (wanted.kind !== 'popular' || page.country === null) return [list];
  // The popular list ranks by the reader's own country when it has members.
  return [countriesWithMembers, { ...list, popularIn: page.country }];
}

/**
 * The names for characters (S1-E3-28): the generator, a language or one page of a list. The screen
 * asks the same question, so the name on the card is the one in the first HTML.
 *
 * @param path - the path without its language
 * @param page - the page's language
 * @returns the page's read, or null for any other address
 */
function namesReads(path: string, page: StartPage): StartRead[] | null {
  const place = parseCharacterNamesPath(path);
  return place === null ? null : [namesReadOf(place, page.language)];
}

/** The pages with one fixed address. */
const wholePathReads: Record<string, ((page: StartPage) => StartRead[]) | undefined> = {
  '/': homeReads,
  '/help': helpReads,
  '/discover': discoverReads,
  '/classics': classicsReads,
  '/forums': forumsReads,
};

/**
 * The reads of a page with a name in its address: "/c/about", "/help/reporting" or "/s/<slug>".
 *
 * @param path - the path without its language or a slash at the end
 * @param page - the path, language and country
 * @returns the page's reads, or null for any other address
 */
function namedPageReads(path: string, page: StartPage): StartRead[] | null {
  const [, area, name] = /^\/(authors|c|help|s)\/([^/]+)$/.exec(path) ?? [];
  if (name === undefined) return null;
  if (area === 'c') return landingReads(name, page.language);
  if (area === 'help') return helpReads(page);
  // S1-E5-17: the page of a classic writer.
  if (area === 'authors') {
    return [{ target: 'rpc/classic_author_page', body: { author_slug: name } }];
  }
  return [{ target: 'rpc/get_story_page', body: { story_slug: name } }];
}

/**
 * The reads one page's first screen makes.
 *
 * @param page - the path, language and country
 * @returns the frame's reads and the page's own; an empty list for a page whose first screen isn't
 *   listed here (it then asks for everything itself, as before)
 */
export function startReadsFor(page: StartPage): StartRead[] {
  const path = page.path.replace(/\/+$/, '') || '/';
  const reads =
    wholePathReads[path]?.(page) ??
    namedPageReads(path, page) ??
    guideReads(path, page) ??
    namesReads(path, page) ??
    promptsReads(path, page) ??
    listReads(path, page);
  return reads === null ? [] : [...frameReads(page), ...reads];
}

/** The reads whose answers hold links: the lists of stories and what they need to be asked. */
const linkTargets: readonly string[] = [
  'rpc/browse_stories',
  countriesWithMembers.target,
  categoriesInOrder.target,
];

/**
 * The reads a robot's page needs for its links (S1-E5-35): the page's lists of stories, and a
 * story's, a chapter's or the guides' own (link-reads.ts).
 *
 * @param page - the path, language, country and part of the list
 * @returns the reads; none for a page without links of its own
 */
export function linkReadsFor(page: StartPage): StartRead[] {
  const path = page.path.replace(/\/+$/, '') || '/';
  const lists = startReadsFor(page).filter((read) => linkTargets.includes(read.target));
  return [...lists, ...ownLinkReads(path, page.language)];
}

/**
 * The language the app will most likely draw this page in: the address's own ("/ro/help", or
 * "/class?open-in=ro" for a page with one address; S1-E18-44), else
 * the browser's own when the site knows it, else English (LANG-3). A visitor who chose another
 * language in this browser is not known here, nor whether staff have closed a language; the
 * answers then simply aren't used.
 * S1-E18-27: before 24 Dec 2026 only English and Romanian counted, so a German visitor's page
 * came with English answers and asked for the German ones only after the English page showed.
 *
 * @param request - the page's request
 * @param offered - the languages the page exists in
 * @returns a language code
 */
export function likelyLanguageOf(
  request: Request,
  offered: readonly InterfaceLanguage[] = interfaceLanguages,
): string {
  const { pathname, searchParams } = new URL(request.url);
  const addressLanguage = pageLanguageOf(pathname);
  if (addressLanguage !== plainAddressLanguage) return addressLanguage;
  const keptLanguage = searchParams.get(PAGE_LANGUAGE_PARAMETER);
  if (isInterfaceLanguage(keptLanguage) && offered.includes(keptLanguage)) return keptLanguage;
  // "ro-RO,ro;q=0.9,en;q=0.8": browsers write the list in the visitor's own order.
  const asked = (request.headers.get('Accept-Language') ?? '')
    .split(',')
    .map((part) => (part.split(';')[0] ?? '').trim());
  return firstVisitLanguageOf(asked, offered);
}

/**
 * The reads both the page's head and the app's first screen make. Their answers depend only on
 * what is asked, never on who asks or on the request's headers, so one answer serves both.
 */
const sharedReads = [
  'rpc/website_places',
  'rpc/website_content',
  'rpc/landing_page',
  // The home page's first HTML writes the live number too (S1-E11-85).
  'rpc/landing_classics_count',
];

/**
 * A fetch that sends each shared question to the database once, however many parts of the page
 * ask it; any other request is sent as it is.
 *
 * @returns a function that works like fetch; every caller gets its own copy of the answer
 */
function sharedFetch(): typeof fetch {
  const sent = new Map<string, Promise<Response>>();
  return async (input, init) => {
    const key = startRequestKey(String(input), typeof init?.body === 'string' ? init.body : '');
    if (!sharedReads.some((name) => key.startsWith(`${name} `))) return fetch(input, init);
    let answer = sent.get(key);
    if (answer === undefined) {
      answer = fetch(input, init);
      sent.set(key, answer);
    }
    return (await answer).clone();
  };
}

/**
 * The visitor's country and region with their signed tokens, as /api/signup-context gives them.
 *
 * @param request - the page's request
 * @param host - the secrets and Cloudflare's country
 * @returns the country, or null without a secret (the browser then asks /api/signup-context)
 */
async function countryFor(request: Request, host: StartDataHost): Promise<StartCountry | null> {
  const signingSecret = host.signingSecret ?? '';
  if (signingSecret === '') return null;
  const now = new Date();
  const ipToken = await makeSignupIpToken(request, {
    scrambleSecret: host.scrambleSecret,
    signingSecret,
    now,
  });
  // The same answer as /api/signup-context, the region's token included (REGION-1): the sign-up
  // form uses this one instead of asking, so a missing part would skip a region's age rule.
  return signupContextOf(request, {
    cloudflareCountry: host.cloudflareCountry,
    cloudflareRegionCode: host.cloudflareRegionCode,
    secret: signingSecret,
    now,
    ipToken,
  });
}

/**
 * A read's arguments, with the Popular row's country in them when that country has members.
 *
 * @param read - the question
 * @param data - the answers so far; the list of countries is waited for here
 * @param countriesAreIn - ends when the list of countries has been answered, well or badly
 * @returns the arguments, or undefined for a table
 */
async function argumentsOf(
  read: StartRead,
  data: StartData,
  countriesAreIn: Promise<unknown>,
): Promise<Record<string, unknown> | undefined> {
  if (read.popularIn === undefined) return read.body;
  await countriesAreIn;
  const countries = data.visitors[`${countriesWithMembers.target} {}`];
  const hasMembers = Array.isArray(countries) && countries.includes(read.popularIn);
  return hasMembers ? { ...read.body, popular_in: read.popularIn } : read.body;
}

/**
 * Makes one read and keeps its answer.
 *
 * @param read - the question
 * @param data - where the answer goes
 * @param settings - the database, with the page's shared fetch and its waiting time
 * @returns true when the answer was kept
 * Errors: none; a read that fails or is refused is left out, and the browser asks for it itself.
 */
async function keepAnswer(
  read: StartRead,
  data: StartData,
  settings: DatabaseSettings,
): Promise<boolean> {
  const address = `${settings.supabaseUrl}/rest/v1/${read.target}`;
  const body = read.body === undefined ? undefined : JSON.stringify(read.body);
  // Step 1: the same headers as the browser's own request (src/lib/supabase.ts).
  const headers = new Headers({
    apikey: settings.anonKey,
    Authorization: `Bearer ${settings.anonKey}`,
    'Accept-Language': data.language,
  });
  if (body !== undefined) headers.set('Content-Type', 'application/json');
  if (data.country?.token) headers.set('X-Viewer-Country', data.country.token);
  try {
    // The page's head may wait for this same answer (sharedFetch), so it ends at the same moment as
    // the head's own reads: a database that hangs must not keep the page (PAGE-WAIT-1).
    const response = await readForPage(settings, address, {
      method: body === undefined ? 'GET' : 'POST',
      headers,
      body,
    });
    if (response.status !== 200) return false;
    // Step 2: kept for everyone, or for visitors only.
    const answers = read.isForEveryone === true ? data.everyone : data.visitors;
    answers[startRequestKey(address, body)] = await response.json();
    return true;
  } catch {
    console.warn(`Start data: ${read.target.split('?')[0]} could not be read.`);
    return false;
  }
}

/**
 * Writes the answers as the element the app reads.
 *
 * @param data - the answers
 * @returns the element's HTML
 */
function dataElement(data: StartData): string {
  // "<" is written as \u003c, so no text inside can end the element or start a tag.
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  return `<script type="application/json" id="${START_DATA_ELEMENT_ID}">${json}</script>\n  `;
}

/**
 * The page's last lines: its links, and the answers when the app will read them.
 *
 * @param reads - the page's reads, ended or as far as they got
 * @returns the HTML that goes before </body>
 */
function lastLines(reads: ReadsUnderWay): string {
  const links = pageLinksHtml(pageLinks(reads.page, reads.data.visitors));
  return reads.isForApp ? links + dataElement(reads.data) : links;
}

/**
 * Where a page's last lines go: before </body>, or at the very end of a page without one.
 *
 * @param html - the built page
 * @returns the place in the text
 */
function endOfBody(html: string): number {
  const bodyEnd = html.lastIndexOf('</body>');
  return bodyEnd === -1 ? html.length : bodyEnd;
}

/**
 * Sends a page in two parts: everything up to </body> now, the answers and the last lines once the
 * reads have ended.
 *
 * @param html - the built page
 * @param reads - the page's reads under way
 * @returns the page's body as a stream
 */
function bodyInTwoParts(html: string, reads: ReadsUnderWay): ReadableStream<Uint8Array> {
  const { readable, writable } = new TransformStream<Uint8Array, Uint8Array>();
  const writer = writable.getWriter();
  const bytes = new TextEncoder();
  const cut = endOfBody(html);
  const send = async () => {
    // Step 1: the page itself, at once.
    await writer.write(bytes.encode(html.slice(0, cut)));
    // Step 2: whatever has arrived when the reads end or the waiting time is up.
    await reads.finished;
    await writer.write(bytes.encode(lastLines(reads) + html.slice(cut)));
    await writer.close();
  };
  // A visitor who left closes the stream, and then nobody waits for the rest: nothing to do.
  send().catch(() => undefined);
  return readable;
}

/**
 * Sends the built page with its links and the answers in it.
 *
 * @param page - the built page
 * @param reads - the page's reads under way
 * @returns the page, marked private when it holds answers; any other kind of answer unchanged
 */
async function pageWithData(page: Response, reads: ReadsUnderWay): Promise<Response> {
  const isHtml = (page.headers.get('Content-Type') ?? '').includes('text/html');
  if (!page.ok || !isHtml) return page;
  const headers = new Headers(page.headers);
  headers.delete('Content-Length');
  headers.delete('ETag');
  // A page without reads holds nothing of this visitor's: its links are the same for everyone.
  if (reads.asked === 0) {
    const html = await page.text();
    const cut = endOfBody(html);
    const whole = html.slice(0, cut) + lastLines(reads) + html.slice(cut);
    return new Response(whole, { status: page.status, headers });
  }
  // A page that went out without its words is kept by nobody (standInPage in page-read.ts).
  if (headers.get('Cache-Control') !== 'no-store') {
    headers.set('Cache-Control', 'private, max-age=0, must-revalidate');
  }
  return new Response(bodyInTwoParts(await page.text(), reads), { status: page.status, headers });
}

/** One page's reads while they run. */
interface ReadsUnderWay {
  /** The page the links are for. */
  page: LinkedPage;
  /** True when the app will read the answers; false for a robot, which gets the links alone. */
  isForApp: boolean;
  /** The answers that have arrived so far. */
  data: StartData;
  /** How many reads the page makes; 0 for a page not listed in startReadsFor(). */
  asked: number;
  /** How many were answered in time so far. */
  inTime: number;
  /** Ends when every read has ended, or when the page has waited long enough. */
  finished: Promise<unknown>;
}

/**
 * The reads one request needs.
 *
 * @param request - the page's request
 * @param page - its path, language, country and part of a list
 * @returns the whole first screen's for a browser, the links' for a robot, none while
 *   the database is slow
 */
function readsNeeded(request: Request, page: StartPage): StartRead[] {
  const readAhead = readAheadFor(request);
  if (readAhead === 'nothing') return [];
  return readAhead === 'links' ? linkReadsFor(page) : startReadsFor(page);
}

/**
 * The database for a robot's reads: lists another robot asked for before come from the cache.
 *
 * @param settings - the database, with the page's shared fetch and its waiting time
 * @param site - the site's own address, where the kept lists have their place
 * @param country - the country sent along with each read, or null when none is sent
 * @returns the same settings with the fetch that keeps the lists
 */
function settingsForRobot(
  settings: DatabaseSettings,
  site: string,
  country: StartCountry | null,
): DatabaseSettings {
  // Without a token the database is told no country (keepAnswer), so none belongs to the answer.
  const toldCountry = country?.token ? country.country : null;
  return { ...settings, fetch: crawlerListFetch(settings.fetch ?? fetch, site, toldCountry) };
}

/**
 * Begins every read the page's first screen makes, or for a robot the reads of its links.
 *
 * @param request - the page's request
 * @param host - the database, the secrets and Cloudflare's country
 * @param settings - the database, with the page's shared fetch and its waiting time
 * @returns the reads under way
 */
function beginReads(
  request: Request,
  host: StartDataHost,
  settings: DatabaseSettings,
): ReadsUnderWay {
  const language = likelyLanguageOf(request);
  const url = new URL(request.url);
  const path = pathWithoutPlace(url.pathname);
  const country = countryOfConnection(request, host.cloudflareCountry);
  const listPage = pageFromSearch(url.searchParams);
  const reads = readsNeeded(request, { path, language, country, listPage });
  const isForApp = readAheadFor(request) === 'first-screen' && reads.length > 0;
  const data: StartData = { language, country: null, everyone: {}, visitors: {} };
  const underWay = { data, inTime: 0 };
  // The signed country first (worked out here, no trip), then every read at once.
  const allReads = (async () => {
    if (reads.length === 0) return;
    data.country = await countryFor(request, host);
    const database = isForApp ? settings : settingsForRobot(settings, url.origin, data.country);
    const keep = async (read: StartRead) => {
      const askedAt = Date.now();
      const isKept = await keepAnswer(read, data, database);
      const isLate = !isForApp && Date.now() - askedAt > LATE_FOR_ROBOT_MILLISECONDS;
      if (isKept && !isLate) underWay.inTime += 1;
      // A nearly empty shelf is read once more in every language, as the app does (S1-E5-24).
      const second = fillingRead(read, data) ?? (isForApp ? null : profileRead(read, data));
      if (second !== null) await keepAnswer(second, data, database);
    };
    // Read's Popular row needs the list of countries first; every other read starts at once.
    const countriesAreIn = reads.includes(countriesWithMembers)
      ? keep(countriesWithMembers)
      : Promise.resolve();
    await Promise.all([
      countriesAreIn,
      ...reads
        .filter((read) => read !== countriesWithMembers)
        .map(async (read) =>
          keep({ ...read, body: await argumentsOf(read, data, countriesAreIn) }),
        ),
    ]);
  })();
  const longestWait = new Promise((resolve) => {
    setTimeout(resolve, isForApp ? LONGEST_WAIT_MILLISECONDS : LONGEST_ROBOT_WAIT_MILLISECONDS);
  });
  // How the reads went is noted when the wait is over, whether or not the page used them.
  const finished = Promise.race([allReads, longestWait]).then(() => {
    noteReadsAhead(isForApp ? 'first-screen' : 'links', reads.length, underWay.inTime);
  });
  const page = linkedPageOf(url, path);
  return Object.assign(underWay, { page, isForApp, asked: reads.length, finished });
}

/**
 * Starts the reads for one page (see the file header).
 *
 * @param request - the page's request
 * @param host - the database, the secrets and Cloudflare's country
 * @returns the settings for the page's own handler and the last step that writes the answers
 */
export function startDataFor(request: Request, host: StartDataHost): StartDataRun {
  const { supabaseUrl, anonKey } = host;
  // Step 1: without a database (a preview build without its settings) the page goes out as it is.
  if (supabaseUrl === '' || anonKey === '') {
    return { settings: { supabaseUrl, anonKey }, intoPage: (answer) => answer };
  }
  // One shared fetch and one waiting time for the page's head and for these answers together.
  const settings = { supabaseUrl, anonKey, fetch: sharedFetch(), giveUp: pageReadLimit() };
  // Step 2: the reads; none for a robot on a page without stories, or while the database is slow.
  const reads = beginReads(request, host, settings);
  return {
    settings,
    // Step 3: once the page is built it leaves; its links and the answers follow in its last lines.
    intoPage: async (answer) => pageWithData(await answer, reads),
  };
}

/** What Cloudflare passes to a page function; only these parts are used. */
export interface StartDataContext {
  request: Request;
  env: { VITE_SUPABASE_URL?: string; VITE_SUPABASE_ANON_KEY?: string };
}

/**
 * startDataFor() with Cloudflare's settings: the country of the connection and the two secrets
 * /api/signup-context uses too (functions/api/signup-context.ts).
 *
 * @param context - the page function's context
 * @returns the same as startDataFor()
 */
export function cloudflareStartData(context: StartDataContext): StartDataRun {
  const env = context.env as StartDataContext['env'] & {
    SIGNUP_CONTEXT_SECRET?: string;
    IP_SCRAMBLE_SECRET?: string;
  };
  const found = (
    context.request as Request & { cf?: { country?: string; regionCode?: string | null } }
  ).cf;
  return startDataFor(context.request, {
    supabaseUrl: env.VITE_SUPABASE_URL ?? '',
    anonKey: env.VITE_SUPABASE_ANON_KEY ?? '',
    cloudflareCountry: found?.country,
    cloudflareRegionCode: found?.regionCode,
    signingSecret: env.SIGNUP_CONTEXT_SECRET,
    scrambleSecret: env.IP_SCRAMBLE_SECRET,
  });
}
