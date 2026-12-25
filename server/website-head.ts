/**
 * Search and share tags for the website's own pages: the home page, the help centre (SEO-FIX-1,
 * words from server/help-home-head.ts) and each help page, at their
 * addresses with a country and language ("/se/sv", "/se/sv/help/<address>"; bundle LOCALISE-1) and
 * at the older ones ("/", "/help/<address>") that forward there (story S1-E11-37; bundle SEO-1b).
 *
 * Why it exists: search engines and share bots (WhatsApp, Facebook, LinkedIn) read a page's HTML
 * and many of them never run its JavaScript, so a single-page app alone shows them only the
 * product name. For these addresses this handler takes the app's index.html, asks
 * website_content() for the live page a visitor from this country sees (never a draft) and writes
 * into the page's <head>: the <title> ("<page title> · <site name>"), the description, a canonical
 * link, the Open Graph and Twitter tags with the page's drawn link card (NEWLOOK-13b, board P05:
 * a help page's or guide's own card, else the site card, from website_link_card()) or, while none
 * is drawn, the site's large share picture (public/link-previews/share.png, S1-E11-38) and the
 * page's language on <html>. The home page
 * also carries the organisation and website data (schema.org) and the search engines'
 * verification codes staff entered in Staff › Settings (S1-E11-38). Staff may fill in a
 * search title and description for each page (src/schemas/websiteContent.ts, pageSearchSchema);
 * when they leave them empty the page's own words are used: the home page's headline and
 * introduction, or the help page's title and first lines. A page staff hid from search engines,
 * and an unknown help address, get noindex. If the database can't be reached, the page goes out
 * unchanged: the tags are a nicety, the page itself must always load.
 * The country and language come from the address. An older address has none: its place is the
 * visitor's country from Cloudflare (CF-IPCountry, as for sign-up, S1-E2-10) in that market's
 * first language, or Romania's English page with no market (decided 17 Oct 2026, 19:16), and its
 * canonical link names the address with the place, so search engines list one address per page.
 * Each page also names its other languages and countries (hreflang) for every open market, plus
 * x-default for visitors from anywhere else (Romania's English page). An
 * address whose language no open market lists gets noindex.
 * The page's own words (the home page's headline, introduction and reasons, or a help page's
 * title and body) also go into the app's root as real HTML text (GROWTH-1, the SEO review of
 * 26 Nov 2026): Bing and most AI crawlers never run JavaScript, so without it they read an empty
 * page. The app replaces those words with the same words when it starts.
 * Who calls it: functions/index.ts, functions/help/[[path]].ts, functions/guides/[[path]].ts and
 * each market's functions/<country>/[[path]].ts on Cloudflare Pages, and
 * server/pages-functions-plugin.ts locally (npm run dev, npm run preview and the end-to-end tests).
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/website_content, website_link_card and
 * landing_classics_count with the public anon key,
 * the shared helpers in server/link-preview.ts, and src/lib/searchWords.ts for the words (shared
 * with Staff › Website › Search and sharing, S1-E11-39).
 * Never logged: the request, the visitor or any page text (CLAUDE.md rule 12).
 */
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
import { missingPageAnswer } from './missing-page.ts';
import { readForPage, standInPage } from './page-read.ts';
import { countryOfConnection } from './signup-context.ts';
import { brandSocialProfiles } from '../src/config/socialProfiles';
import { fillClassicsCount } from '../src/features/landing-pages/lib/classicsCount';
import {
  fetchGuideHead,
  guideStructuredDataTag,
  parseGuideAddress,
  type GuideAddress,
  type GuideArticleData,
} from './guide-head.ts';
import { helpHomeHead } from './help-home-head.ts';
import { plainWordsOf, textOf, websitePageWords } from '../src/lib/searchWords';
import { fitSearchTitle } from '../src/lib/searchTitle';
import { searchTitleExtras } from '../src/lib/searchTitleWords';
import {
  isKnownPlace,
  pathAtPlace,
  pathWithoutPlace,
  placeOfPath,
  listedLanguagesOf,
  plainAddressLanguage,
  type WebsiteMarket,
  type WebsitePlace,
} from '../src/lib/websitePlace';

/** Kept here for the tests and older callers: the shared Markdown-to-words helper. */
export { plainWordsOf } from '../src/lib/searchWords';

/**
 * A website address this handler answers: the home page, the help centre (SEO-FIX-1), one help
 * page by its address, or a writing guides page (GUIDES-2, server/guide-head.ts), with the country and language the address
 * starts with (null for an older address without them).
 */
export type WebsiteAddress = { place: WebsitePlace | null } & (
  | { kind: 'home_page' }
  | { kind: 'help_home' }
  | { kind: 'help_page'; entryKey: string }
  | GuideAddress
);

/** Another language or country a page can be read in, for its hreflang link. */
export interface PageAlternate {
  /** For example "sv-SE". */
  hreflang: string;
  url: string;
}

/** What the head tags carry for one page. */
export interface WebsiteHead {
  /** The title share cards show, without the site's name. */
  title: string;
  /**
   * What goes before the site's name in <title>: the same words the app's own screen uses, so the
   * browser tab and search results agree (WebsiteHomePage, HelpPageView). Empty for the site's
   * name alone (a home page with no search title).
   */
  tabTitle: string;
  /** The description; empty when the page has no words to use. */
  description: string;
  /** The page's language ("ro", "en"), for <html lang>. */
  language: string;
  /** True when staff asked search engines not to list the page. */
  isHidden: boolean;
  /**
   * The home page only: the search engines' verification codes staff entered in Staff › Settings
   * (S1-E11-38); null on every other page, which carries neither the codes nor the organisation.
   */
  homeExtras: { googleCode: string; bingCode: string } | null;
  /**
   * The page's own words, written into the first HTML as real text (GROWTH-1): search and answer
   * engines that never run JavaScript (Bing's and most AI crawlers) read the same headline and
   * paragraphs a visitor sees. Missing when the page has no words to show.
   */
  visible?: VisibleWords;
  /**
   * A writing guide only (GUIDES-3): its Article and BreadcrumbList data, written as JSON-LD, and
   * the reason the share card says "article".
   */
  article?: GuideArticleData;
  /**
   * The page's drawn link card (NEWLOOK-13b, board P05): a help page's or a guide's own card, or
   * the site card for every other page. Null or left out while none is drawn, and the page keeps
   * the site's share picture.
   */
  card?: LinkCard | null;
}

/** A heading and its paragraphs, as plain text (never HTML). */
export interface VisibleWords {
  heading: string;
  paragraphs: string[];
  /**
   * The home page's "Before you join" questions with their answers (SEO-FIX-4): the page shows
   * them as a list that opens one at a time, so they are the page's own words. Missing elsewhere.
   */
  questions?: { heading: string; items: VisibleQuestion[] };
}

/** One question and its answer as plain words, for the first HTML (SEO-FIX-4). */
export interface VisibleQuestion {
  question: string;
  answer: string;
}

/** What the handler needs from its host (Cloudflare or the local plugin). */
export interface WebsiteHeadHost {
  /** The app's index.html as the host would serve it. */
  fetchIndexHtml: () => Promise<Response>;
  /** The head for an address read at a place, or null when there is no live page. */
  findHead: (address: WebsiteAddress, place: WebsitePlace) => Promise<WebsiteHead | null>;
  /** The markets and their languages: which places exist. */
  findMarkets: () => Promise<WebsiteMarket[]>;
  /** Cloudflare's own idea of the visitor's country (request.cf.country), when it has one. */
  cloudflareCountry?: string;
}

/** Help page addresses: the same pattern as every CMS entry key (entryKeySchema). */
const helpAddressPattern = /^[a-z0-9][a-z0-9-]{0,59}$/;

/** The site's large share picture, the emblem on plum (scripts/make-share-picture.ts, S1-E11-38). */
const SHARE_PICTURE = '/link-previews/share.png';

/** Its size: what share cards ask for, so they show it large (summary_large_image). */
const SHARE_PICTURE_WIDTH = 1200;
const SHARE_PICTURE_HEIGHT = 630;

/** The emblem the organisation data names as the site's logo (LOGO-1). */
const LOGO_PICTURE = '/brand/apple-touch-icon.png';

/** What a verification code may hold: the letters, digits, "-" and "_" Google and Bing use. */
const verificationCodePattern = /^[A-Za-z0-9_-]{1,100}$/;

/**
 * Reads a website address from a path.
 *
 * @param pathname - the request's path, for example "/", "/help/reporting" (English) or
 *   "/sv", "/ro/help/raportare" (LANG-1: the language in front, never a country)
 * @returns the address, or null for any other path; every address under "guides" goes to
 *   parseGuideAddress (server/guide-head.ts)
 */
export function parseWebsiteAddress(pathname: string): WebsiteAddress | null {
  // Step 1: the language, when the path starts with one (none means English).
  const trimmed = pathname.replace(/\/+$/, '');
  const place = placeOfPath(trimmed);
  const page = pathWithoutPlace(trimmed);
  if (page === '/' || page === '') return { kind: 'home_page', place };
  const parts = page.split('/');
  // parts[0] is the empty text before the first slash; then "guides" and what follows it.
  if (parts[1] === 'guides') {
    const guideAddress = parseGuideAddress(parts.slice(2));
    return guideAddress === null ? null : { ...guideAddress, place };
  }
  // Otherwise the help centre or one help page.
  const helpAddress = parseHelpAddress(parts);
  return helpAddress === null ? null : { ...helpAddress, place };
}

/**
 * Reads a help address from a path's parts.
 *
 * @param parts - the path without its place, split on "/" ("", "help", "<address>")
 * @returns the help centre for "help" alone (SEO-FIX-1: it went out with no head at all before),
 *   a help page for "help/<address>", or null for anything else
 */
function parseHelpAddress(
  parts: string[],
): { kind: 'help_home' } | { kind: 'help_page'; entryKey: string } | null {
  if (parts[1] !== 'help') return null;
  if (parts.length === 2) return { kind: 'help_home' };
  if (parts.length !== 3) return null;
  const entryKey = parts[2] ?? '';
  return helpAddressPattern.test(entryKey) ? { kind: 'help_page', entryKey } : null;
}

/** The parts of a page's search fields the head reads (any of them may be missing). */
interface SearchFields {
  title?: unknown;
  description?: unknown;
  hidden?: unknown;
}

/** One row of website_content() as the REST endpoint answers it. */
interface WebsiteContentRow {
  entry_key: string;
  language_code: string;
  content: Record<string, unknown> & { search?: SearchFields };
}

/**
 * Turns the live page into its head: staff's search fields first, the page's own words when a
 * field is empty.
 *
 * @param address - which page was asked for
 * @param row - the live version, as website_content() answered it
 * @returns the head
 */
export function websiteHeadFrom(
  address: WebsiteAddress & { kind: 'home_page' | 'help_page' },
  row: WebsiteContentRow,
): WebsiteHead {
  // Step 1: staff's search fields first, the page's own words when a field is empty
  // (src/lib/searchWords.ts, shared with Staff › Website › Search and sharing, S1-E11-39).
  const words = websitePageWords(address.kind, row.content);
  return {
    title: words.title,
    // The tab shows staff's search title, or the page's own title: a help page's title
    // (S1-E11-12), the home page's headline. Before SEO-FIX-4 the home page showed the site's
    // name alone without a search title, which Bing marked as too short (14 Dec 2026).
    tabTitle: words.title,
    description: words.description,
    language: row.language_code,
    isHidden: words.isHidden,
    homeExtras: address.kind === 'home_page' ? { googleCode: '', bingCode: '' } : null,
    visible: visibleWordsOf(address.kind, row.content),
  };
}

/**
 * The page's own words for the first HTML (GROWTH-1): the home page's headline, the line under it
 * and the headings and lines of its blocks (NEWLOOK-3b: the note under the buttons, "Everything a
 * story needs", "Start in 3 steps", "What you get, free" and the closing band), or a help page's title and
 * its body as plain words. Only what the live page already shows; staff's search fields never
 * appear as page text, and the fields the new landing no longer draws (points, reasons) are left
 * out.
 *
 * @param kind - the home page or a help page
 * @param content - the live version's content
 * @returns the words, or undefined when there is no heading to show
 */
export function visibleWordsOf(
  kind: 'home_page' | 'help_page',
  content: Record<string, unknown>,
): VisibleWords | undefined {
  // Step 1: a help page is its title and its body's words.
  if (kind === 'help_page') {
    const heading = textOf(content.title);
    const body = plainWordsOf(textOf(content.body));
    return heading === '' ? undefined : { heading, paragraphs: body === '' ? [] : [body] };
  }
  // Step 2: the home page is its headline, then the line under it and each block in page order.
  const heading = `${textOf(content.headlineFirst)} ${textOf(content.headlineSecond)}`.trim();
  if (heading === '') return undefined;
  const parts = recordOf(content.storyParts);
  const steps = recordOf(content.steps);
  const stay = recordOf(content.stay);
  const closing = recordOf(content.closing);
  const paragraphs = [
    textOf(content.lede),
    textOf(content.heroNote),
    textOf(content.factsLine),
    textOf(parts.heading),
    textOf(parts.lede),
    // SEO-FIX-4: each of the four tabs' heading and words (Write, Read, Together, Classes); the
    // page shows one tab at a time, and every tab is one press away, so they are its own words.
    ...storyPartNames.map((name) => storyPartLineOf(parts[name])),
    textOf(steps.heading),
    ...listOf(steps.items).map(titledLineOf),
    textOf(stay.heading),
    ...listOf(stay.cards).map(titledLineOf),
    textOf(closing.heading),
    textOf(closing.body),
  ];
  return { heading, paragraphs: paragraphs.filter((paragraph) => paragraph !== '') };
}

/** A stored list, or an empty one when the content holds anything else. */
function listOf(value: unknown): unknown[] {
  return Array.isArray(value) ? value : [];
}

/** A stored block, or an empty one when the content holds anything else. */
function recordOf(value: unknown): Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
    ? (value as Record<string, unknown>)
    : {};
}

/** The four tabs of "Everything a story needs", in the order the page shows them. */
const storyPartNames = ['write', 'read', 'together', 'classes'] as const;

/**
 * One tab of "Everything a story needs" as one line: its heading and words, then what its picture
 * says (S1-E11-85): Together's line of a story, and the class points and tools of Classes.
 */
function storyPartLineOf(part: unknown): string {
  const { heading, body, line, lineRest, figure, figureLabel, points } = recordOf(part);
  const story = [textOf(line), textOf(lineRest)].join(' ').trim();
  const classPoints = `${textOf(figure)} ${textOf(figureLabel)}`.trim();
  const tools = listOf(points).map(textOf).filter(Boolean).join(', ');
  return [textOf(heading), textOf(body), story, classPoints, tools]
    .filter((piece) => piece !== '')
    .join('. ')
    .replace(/([.!?])\./g, '$1');
}

/**
 * The home page's questions as plain words (SEO-FIX-4), from website_content('question'): the
 * ones marked for the home page or both, in their order, with each answer's Markdown as words.
 *
 * @param heading - the home page's questions heading ("Before you join")
 * @param rows - the live questions
 * @returns the questions block, or undefined when there is no heading or no question
 */
export function homeQuestionsOf(
  heading: string,
  rows: { content: Record<string, unknown> }[],
): VisibleWords['questions'] {
  // Step 1: only the questions the home page shows, in staff's order.
  const shown = rows
    .filter((row) => row.content.showOn !== 'help')
    .sort((first, second) => positionOf(first.content) - positionOf(second.content));
  // Step 2: each as its question and its answer's plain words; a half-empty one is left out.
  const items = shown
    .map((row) => ({
      question: textOf(row.content.question),
      answer: plainWordsOf(textOf(row.content.answer)),
    }))
    .filter((item) => item.question !== '' && item.answer !== '');
  if (heading === '' || items.length === 0) return undefined;
  return { heading, items };
}

/** A question's place in the list; one without a number goes last. */
function positionOf(content: Record<string, unknown>): number {
  return typeof content.position === 'number' ? content.position : Number.MAX_SAFE_INTEGER;
}

/** One step or card as one sentence pair: "Join free. An email and a pen name …". */
function titledLineOf(card: unknown): string {
  const { title, body } = recordOf(card);
  return [textOf(title), textOf(body)].filter((part) => part !== '').join('. ');
}

/**
 * Writes the page's own words as HTML for the app's root, where they wait until the app starts
 * and the app replaces them with the same words (as the story page's footer does, CALM-9s). While
 * they wait they are out of sight (screen readers still read them) and the start-up placeholder in
 * index.html shows grey blocks instead; nothing is said here that the page itself doesn't show
 * (injectIntoRoot). Every word is escaped; "{{productName}}" in CMS text becomes the site's name.
 *
 * @param words - the heading and paragraphs, or undefined
 * @param siteName - the site's name from index.html
 * @returns the HTML, or an empty text when there is nothing to show
 */
export function visibleWordsHtml(words: VisibleWords | undefined, siteName: string): string {
  if (words === undefined) return '';
  const named = (text: string) => escapeHtml(withoutTokens(text, siteName));
  const paragraphs = words.paragraphs.map((paragraph) => `<p>${named(paragraph)}</p>`).join('');
  // SEO-FIX-4: the home page's questions, each a heading and its answer, under their own heading.
  const questions =
    words.questions === undefined
      ? ''
      : `<h2>${named(words.questions.heading)}</h2>` +
        words.questions.items
          .map((item) => `<h3>${named(item.question)}</h3><p>${named(item.answer)}</p>`)
          .join('');
  return `<main><h1>${named(words.heading)}</h1>${paragraphs}${questions}</main>`;
}

/**
 * CMS text with its tokens filled in: "{{productName}}" becomes the site's name, and any other
 * token only the live page knows ("{{classicsCount}}", LANDING-FIX-1a) is left out with the space
 * after it, so the first HTML never shows a raw token ("4,475 classics" reads "classics").
 *
 * @param text - the stored words
 * @param siteName - the site's name
 * @returns the words
 */
export function withoutTokens(text: string, siteName: string): string {
  return text
    .replaceAll('{{productName}}', siteName)
    .replace(/\{\{\w+\}\}\s?/g, '')
    .trim();
}

/**
 * A page's head with the tokens in its words filled in (S1-E11-62): a guide's line may name the
 * site ("What {{productName}} may do with a story"), and search results must show the name.
 *
 * @param head - the head as staff wrote it
 * @param siteName - the site's name from index.html
 * @returns the head with plain words in its titles, description and structured data (the visible
 *   words are filled in by visibleWordsHtml)
 */
function withFilledWords(head: WebsiteHead, siteName: string): WebsiteHead {
  const filled = (text: string) => withoutTokens(text, siteName);
  // Step 1: the words of the search and share tags.
  const words = {
    title: filled(head.title),
    tabTitle: filled(head.tabTitle),
    description: filled(head.description),
  };
  if (head.article === undefined) return { ...head, ...words };
  // Step 2: a guide's structured data repeats them.
  const { author, crumbs } = head.article;
  const article: GuideArticleData = {
    ...head.article,
    headline: filled(head.article.headline),
    description: filled(head.article.description),
    author: author === null ? null : { ...author, name: filled(author.name) },
    crumbs: crumbs.map((crumb) => ({ ...crumb, name: filled(crumb.name) })),
  };
  return { ...head, ...words, article };
}

/**
 * Asks the database for a website page's head.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the home page, the help centre, a help page or a guides page
 * @param place - the country and language to read the page in
 * @returns the head, or null when there is no live page at that address
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchWebsiteHead(
  settings: DatabaseSettings,
  address: WebsiteAddress,
  place: WebsitePlace,
): Promise<WebsiteHead | null> {
  // Step 1: the page and its drawn card at once, so the page waits for one trip (SPEED-2).
  const [head, card] = await Promise.all([
    fetchPageHead(settings, address, place),
    websiteLinkCardOrNull(settings, address, place.language),
  ]);
  // Step 2 (NEWLOOK-13b): the card joins the head; a card that can't be read leaves the share
  // picture. A page not yet written in this language answers in English, and so does its card.
  if (head === null) return null;
  const isSameLanguage = head.language === place.language;
  head.card = isSameLanguage ? card : await websiteLinkCardOrNull(settings, address, head.language);
  return head;
}

/**
 * The database part of a page's head, before its drawn card: the help centre from the locale
 * files, the guides from server/guide-head.ts, the home page and help pages from website_content().
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the website address
 * @param place - the country and language to read the page in
 * @returns the head, or null when there is no live page
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function fetchPageHead(
  settings: DatabaseSettings,
  address: WebsiteAddress,
  place: WebsitePlace,
): Promise<WebsiteHead | null> {
  // SEO-FIX-1: the help centre's words are interface text, read from the locale files.
  if (address.kind === 'help_home') return helpHomeHead(place);
  // The writing guides read their own kinds (server/guide-head.ts, GUIDES-2).
  if (address.kind !== 'home_page' && address.kind !== 'help_page') {
    return fetchGuideHead(settings, address, place);
  }
  // Step 1: the public read of live content, as a visitor (the anon key); the database picks the
  // wanted language before English and the country's wording before the shared page.
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/website_content`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        wanted_kind: address.kind,
        visitor_country: place.country.toUpperCase(),
        wanted_language: place.language,
      }),
    },
  );
  if (!response.ok) throw new Error(`website_content answered ${response.status}`);
  // Step 2: the home page's one row, or the help page with this address.
  const rows = (await response.json()) as WebsiteContentRow[];
  const wantedKey = address.kind === 'home_page' ? 'home' : address.entryKey;
  const row = rows.find((candidate) => candidate.entry_key === wantedKey);
  if (row === undefined) return null;
  const head = websiteHeadFrom(address, row);
  // Step 3: the home page also carries the search engines' verification codes (S1-E11-38) and,
  // in its first HTML, the questions under "Before you join" (SEO-FIX-4).
  if (head.homeExtras !== null) {
    await addHomeExtras(head, { settings, place, heading: textOf(row.content.questionsHeading) });
  }
  return head;
}

/**
 * Adds what only the home page's head has: the verification codes, the questions and the live
 * number of classics in its words (S1-E11-85). All are read at once, so the page waits for one
 * trip, not three (SPEED-2); the number is one of the page's own start reads (start-data.ts).
 *
 * @param head - the home page's head, changed in place
 * @param from.settings - the Supabase address and public anon key
 * @param from.place - the country and language the home page is read at
 * @param from.heading - the home page's questions heading
 */
async function addHomeExtras(
  head: WebsiteHead,
  from: { settings: DatabaseSettings; place: WebsitePlace; heading: string },
): Promise<void> {
  const [codes, questions, classicsCount] = await Promise.all([
    fetchVerificationCodes(from.settings),
    head.visible === undefined
      ? undefined
      : fetchHomeQuestions(from.settings, from.place, from.heading),
    head.visible === undefined ? null : fetchClassicsCount(from.settings),
  ]);
  head.homeExtras = codes;
  if (head.visible === undefined) return;
  head.visible = withClassicsCount({ ...head.visible, questions }, classicsCount, head.language);
}

/**
 * The page's words with {{classicsCount}} filled in, as the page itself fills it.
 *
 * @param words - the home page's words and questions
 * @param count - the number, or null when it couldn't be read ("thousands of" stands in)
 * @param language - the words' language
 * @returns the words with the number in place of each token
 */
export function withClassicsCount(
  words: VisibleWords,
  count: number | null,
  language: string,
): VisibleWords {
  const filled = (text: string) => fillClassicsCount(text, count, language);
  return {
    ...words,
    paragraphs: words.paragraphs.map(filled),
    ...(words.questions === undefined
      ? {}
      : {
          questions: {
            ...words.questions,
            items: words.questions.items.map((item) => ({ ...item, answer: filled(item.answer) })),
          },
        }),
  };
}

/**
 * Reads how many classics a visitor can open.
 *
 * @param settings - the Supabase address and public anon key
 * @returns the number, or null when it can't be read (a nicety, never a reason to fail)
 */
export async function fetchClassicsCount(settings: DatabaseSettings): Promise<number | null> {
  try {
    const response = await readForPage(
      settings,
      `${settings.supabaseUrl}/rest/v1/rpc/landing_classics_count`,
      {
        method: 'POST',
        headers: {
          apikey: settings.anonKey,
          Authorization: `Bearer ${settings.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: '{}',
      },
    );
    if (!response.ok) throw new Error(`landing_classics_count answered ${response.status}`);
    const count: unknown = await response.json();
    return typeof count === 'number' ? count : null;
  } catch {
    console.warn('Website head: the number of classics could not be read.');
    return null;
  }
}

/**
 * Reads the home page's questions for its first HTML (SEO-FIX-4).
 *
 * @param settings - the Supabase address and public anon key
 * @param place - the country and language the home page is read at
 * @param heading - the home page's questions heading
 * @returns the questions block, or undefined when there are none or they can't be read (the
 *   page's other words still go out: the questions are a nicety, never a reason to fail)
 */
async function fetchHomeQuestions(
  settings: DatabaseSettings,
  place: WebsitePlace,
  heading: string,
): Promise<VisibleWords['questions']> {
  try {
    const response = await readForPage(
      settings,
      `${settings.supabaseUrl}/rest/v1/rpc/website_content`,
      {
        method: 'POST',
        headers: {
          apikey: settings.anonKey,
          Authorization: `Bearer ${settings.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          wanted_kind: 'question',
          visitor_country: place.country.toUpperCase(),
          wanted_language: place.language,
        }),
      },
    );
    if (!response.ok) throw new Error(`website_content answered ${response.status}`);
    return homeQuestionsOf(heading, (await response.json()) as WebsiteContentRow[]);
  } catch {
    console.warn('Website head: the home questions could not be read; the page went out without.');
    return undefined;
  }
}

/**
 * What website_link_card() is asked for one address: a help page and a guide have cards of their
 * own; every other page (the home page, the help centre, the guides' home, areas and authors)
 * shares the site card (board P05).
 *
 * @param address - the website address
 * @returns the kind and key to ask for
 */
export function linkCardRequestOf(address: WebsiteAddress): { kind: string; key: string | null } {
  if (address.kind === 'help_page') return { kind: 'help_page', key: address.entryKey };
  if (address.kind === 'guide') return { kind: 'guide', key: address.entryKey };
  return { kind: 'home_page', key: null };
}

/**
 * Asks the database for a website page's drawn card (NEWLOOK-13b).
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the website address
 * @param language - the page's language; the cards exist in every language of the site (S1-E18-36)
 * @returns the card, or null while none is drawn or when the database can't answer (the page then
 *   keeps the site's share picture: the card is a nicety)
 */
export async function websiteLinkCardOrNull(
  settings: DatabaseSettings,
  address: WebsiteAddress,
  language: string,
): Promise<LinkCard | null> {
  const wanted = linkCardRequestOf(address);
  try {
    const response = await readForPage(
      settings,
      `${settings.supabaseUrl}/rest/v1/rpc/website_link_card`,
      {
        method: 'POST',
        headers: {
          apikey: settings.anonKey,
          Authorization: `Bearer ${settings.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          wanted_kind: wanted.kind,
          wanted_key: wanted.key,
          wanted_language: language,
        }),
      },
    );
    if (!response.ok) throw new Error(`website_link_card answered ${response.status}`);
    const card = (await response.json()) as { path: string; alt: string } | null;
    return linkCardFrom(settings.supabaseUrl, card);
  } catch {
    console.warn('Website head: the link card could not be read; the share picture stays.');
    return null;
  }
}

/** One market as the REST endpoint answers it. */
interface MarketRow {
  country_code: string;
  languages: string[];
  /** The open languages of an open market: the ones search engines are told about. */
  listed_languages: string[];
}

/**
 * Reads the markets and their languages: which places exist (LOCALISE-1).
 *
 * @param settings - the Supabase address and public anon key
 * @returns the markets
 * Errors: throws when the database answers with an error or can't be reached.
 */
export async function fetchWebsiteMarkets(settings: DatabaseSettings): Promise<WebsiteMarket[]> {
  // website_places() is a database function, so the request is a POST with no arguments.
  const address = `${settings.supabaseUrl}/rest/v1/rpc/website_places`;
  const response = await readForPage(settings, address, {
    method: 'POST',
    headers: {
      apikey: settings.anonKey,
      Authorization: `Bearer ${settings.anonKey}`,
      'Content-Type': 'application/json',
    },
    body: '{}',
  });
  if (!response.ok) throw new Error(`markets answered ${response.status}`);
  const rows = (await response.json()) as MarketRow[];
  return rows.map((row) => ({
    countryCode: row.country_code,
    languages: row.languages,
    listedLanguages: row.listed_languages,
  }));
}

/**
 * Lists the other languages a page can be read in (hreflang), LANG-1.
 *
 * @param markets - the markets list; every language an open market lists counts once
 * @param origin - the site's origin
 * @param page - the page's own path ("/", "/help/reporting")
 * @returns one alternate per language, the page's own included (as search engines ask), then
 *   "x-default": the plain English address, which every visitor without a page in their own
 *   language reads (Robert, 17 Dec 2026: English is the default, other languages sit on top)
 */
export function pageAlternates(
  markets: WebsiteMarket[],
  origin: string,
  page: string,
): PageAlternate[] {
  const alternates: PageAlternate[] = listedLanguagesOf(markets).map((language) => ({
    hreflang: language,
    url: `${origin}${pathAtPlace({ country: '', language }, page)}`,
  }));
  // The page for everyone else: English at the plain address, only when languages are listed.
  if (alternates.length > 0) {
    const english = { country: '', language: plainAddressLanguage };
    alternates.push({ hreflang: 'x-default', url: `${origin}${pathAtPlace(english, page)}` });
  }
  return alternates;
}

/** One public setting as the REST endpoint answers it. */
interface SettingRow {
  key: string;
  value: unknown;
}

/**
 * Reads the verification codes from the public settings (S1-E11-38).
 *
 * @param settings - the Supabase address and public anon key
 * @returns the two codes; empty ones when a setting is empty or can't be read, because the page
 *   matters more than the codes
 */
export async function fetchVerificationCodes(
  settings: DatabaseSettings,
): Promise<{ googleCode: string; bingCode: string }> {
  const address = `${settings.supabaseUrl}/rest/v1/settings?select=key,value&is_public=eq.true&key=in.(search_verification_google,search_verification_bing)`;
  const response = await readForPage(settings, address, {
    headers: { apikey: settings.anonKey, Authorization: `Bearer ${settings.anonKey}` },
  });
  if (!response.ok) return { googleCode: '', bingCode: '' };
  const rows = (await response.json()) as SettingRow[];
  const codeOf = (key: string) => textOf(rows.find((row) => row.key === key)?.value);
  return {
    googleCode: codeOf('search_verification_google'),
    bingCode: codeOf('search_verification_bing'),
  };
}

/**
 * The home page's extra tags (S1-E11-38): the verification meta tags staff entered (meta tags
 * only, never a script: CLAUDE.md rule 7), and the organisation and website data search engines
 * use for the site's name and logo, with the name read from index.html (names are settings).
 *
 * @param extras - the verification codes
 * @param page - the site's name and origin, the home page's description (GEO-1; left out of the
 *   data when empty) and the languages the site can be read in (English and Romanian when left out)
 * @returns the tags
 */
export function homeExtraTags(
  extras: { googleCode: string; bingCode: string },
  page: { siteName: string; origin: string; description?: string; languages?: string[] },
): string[] {
  const tags: string[] = [];
  // Step 1: a code goes in only when it looks like one, so a typo can't break the page.
  if (verificationCodePattern.test(extras.googleCode)) {
    tags.push(`<meta name="google-site-verification" content="${extras.googleCode}">`);
  }
  if (verificationCodePattern.test(extras.bingCode)) {
    tags.push(`<meta name="msvalidate.01" content="${extras.bingCode}">`);
  }
  // Step 2: the organisation and the website (schema.org), in one block. GEO-1: both carry an
  // @id so AI search and search engines read them as one entity (the website is published by the
  // organisation), the home page's description says what the site is, and the website names every
  // language it is open in (S1-E18-02). SEO-SAMEAS-1: the organisation
  // names every official social profile as sameAs, from the one list in src/config/socialProfiles.ts.
  const home = `${page.origin}/`;
  const organisationId = `${home}#organization`;
  const description = page.description ?? '';
  const describedAs = description === '' ? {} : { description };
  const data = {
    '@context': 'https://schema.org',
    '@graph': [
      {
        '@type': 'Organization',
        '@id': organisationId,
        name: page.siteName,
        url: home,
        logo: `${page.origin}${LOGO_PICTURE}`,
        sameAs: brandSocialProfiles.map((profile) => profile.url),
        ...describedAs,
      },
      {
        '@type': 'WebSite',
        '@id': `${home}#website`,
        name: page.siteName,
        url: home,
        inLanguage: page.languages ?? ['en', 'ro'],
        publisher: { '@id': organisationId },
        ...describedAs,
      },
    ],
  };
  // "<" is written as \u003c, so nothing in a name can close the script element.
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  tags.push(`<script type="application/ld+json">${json}</script>`);
  return tags;
}

/**
 * The page's picture tags: its drawn link card when there is one (NEWLOOK-13b, board P05),
 * otherwise the site's share picture (S1-E11-38).
 *
 * @param head - the page's head
 * @param page - the site's name and origin
 * @returns the og:image and twitter:card tags
 */
export function pictureTagsOf(
  head: WebsiteHead,
  page: { siteName: string; origin: string },
): string[] {
  if (head.card !== null && head.card !== undefined) return linkCardTags(head.card);
  return sharePictureTags(page);
}

/**
 * The site's share picture as picture tags (S1-E11-38): what a page shows while it has no drawn
 * card. Also used by the log-in page's head (server/join-head.ts, LINKCARDS-V88).
 *
 * @param page - the site's name (the picture's alt text) and origin
 * @returns the og:image and twitter:card tags
 */
export function sharePictureTags(page: { siteName: string; origin: string }): string[] {
  const picture = `${page.origin}${SHARE_PICTURE}`;
  return [
    `<meta property="og:image" content="${escapeHtml(picture)}">`,
    `<meta property="og:image:width" content="${SHARE_PICTURE_WIDTH}">`,
    `<meta property="og:image:height" content="${SHARE_PICTURE_HEIGHT}">`,
    `<meta property="og:image:alt" content="${escapeHtml(page.siteName)}">`,
    `<meta name="twitter:card" content="summary_large_image">`,
  ];
}

/**
 * Everything the head adds to the page's <head>.
 *
 * @param head - the page's head
 * @param page - the page's address, the site's name, the site's origin and, when there are any,
 *   the other places the page can be read at and the site's open languages (for the home page's data)
 * @returns the tags as one HTML text
 */
export function websiteHeadTags(
  head: WebsiteHead,
  page: {
    url: string;
    siteName: string;
    origin: string;
    alternates?: PageAlternate[];
    languages?: string[];
  },
): string {
  const tags = [
    `<link rel="canonical" href="${escapeHtml(page.url)}">`,
    // A guide is an article to share cards (GUIDES-3); every other page is the website.
    `<meta property="og:type" content="${head.article === undefined ? 'website' : 'article'}">`,
    `<meta property="og:site_name" content="${escapeHtml(page.siteName)}">`,
    `<meta property="og:title" content="${escapeHtml(head.title)}">`,
    `<meta property="og:url" content="${escapeHtml(page.url)}">`,
    ...pictureTagsOf(head, page),
    `<meta name="twitter:title" content="${escapeHtml(head.title)}">`,
  ];
  // Step 1: the description only when there are words for it.
  if (head.description !== '') {
    const description = escapeHtml(head.description);
    tags.push(
      `<meta name="description" content="${description}">`,
      `<meta property="og:description" content="${description}">`,
      `<meta name="twitter:description" content="${description}">`,
    );
  }
  // Step 2: a page staff hid from search engines says so (the header says it too).
  if (head.isHidden) tags.push('<meta name="robots" content="noindex">');
  // The same page in each language of each open market (LOCALISE-1).
  for (const alternate of page.alternates ?? []) {
    tags.push(
      `<link rel="alternate" hreflang="${escapeHtml(alternate.hreflang)}" href="${escapeHtml(alternate.url)}">`,
    );
  }
  // Step 3: the home page's verification codes and organisation data (S1-E11-38).
  if (head.homeExtras !== null) {
    const { description } = head;
    tags.push(...homeExtraTags(head.homeExtras, { ...page, description }));
  }
  // Step 4: a guide's Article and BreadcrumbList data (GUIDES-3).
  if (head.article !== undefined) {
    tags.push(
      guideStructuredDataTag(head.article, { ...page, logo: `${page.origin}${LOGO_PICTURE}` }),
    );
  }
  return tags.join('\n    ');
}

/**
 * The <title> text: the page's tab title, the words for its kind of page that fit, then the
 * site's name (src/lib/searchTitle.ts, SEO-FIX-4: about 50 to 60 characters; Google's advice: the
 * brand at the start or the end). The site's name alone when there is no tab title.
 *
 * @param head - the page's head
 * @param siteName - the site's name from index.html
 * @param extras - the words for the page's kind ("Help for writers and readers"), most useful
 *   first; none by default
 * @returns the text
 */
export function documentTitleOf(
  head: WebsiteHead,
  siteName: string,
  extras: readonly string[] = [],
): string {
  return fitSearchTitle(withoutTokens(head.tabTitle, siteName), extras, siteName);
}

/**
 * The extra title words for a website address's kind of page (SEO-FIX-4). The home page has none:
 * its title is the headline or staff's search title.
 *
 * @param address - the website address
 * @param language - the page's language
 * @returns the extra parts, most useful first
 */
export function titleExtrasOf(address: WebsiteAddress, language: string): string[] {
  if (address.kind === 'home_page') return [];
  return searchTitleExtras(address.kind, language);
}

/**
 * Writes the page's <title>, marked so the app puts the site's name back once the visitor moves
 * to another screen (src/app/shell/useServerHeadReset.ts).
 *
 * @param html - the app's index.html
 * @param title - the new <title> text
 * @param siteName - the site's name, kept on the element for the app
 * @returns the changed page
 */
export function withMarkedTitle(html: string, title: string, siteName: string): string {
  const marked = `<title data-page-head data-site-name="${escapeHtml(siteName)}">${escapeHtml(title)}</title>`;
  return html.replace(/<title>[^<]*<\/title>/, marked);
}

/**
 * Sets <html lang> to the page's language, so search engines know which language the page is in.
 *
 * @param html - the app's index.html
 * @param language - a language code from the database ("ro", "en")
 * @returns the changed page; unchanged when the code isn't a plain language code
 */
export function withLanguage(html: string, language: string): string {
  if (!/^[a-z]{2,3}(-[A-Z]{2})?$/.test(language)) return html;
  return html.replace(/<html lang="[^"]*">/, `<html lang="${language}">`);
}

/**
 * Finds the place a request is read at and the page's head there.
 *
 * @param request - the request
 * @param address - its website address
 * @param host - the host's reads
 * @returns the markets, the place (null when the address names one that isn't a market) and the
 *   head (null when there is no live page)
 * Errors: throws when the database can't be reached.
 */
async function readPage(request: Request, address: WebsiteAddress, host: WebsiteHeadHost) {
  const markets = await host.findMarkets();
  // The language comes only from the address (LANG-1): English when it names none. A language
  // no market offers has no page.
  const language = address.place?.language ?? plainAddressLanguage;
  // A language a market offers but doesn't list yet (a closed language) still opens in
  // the app, but is not for search engines until staff list it (LANG-1: hreflang names listed
  // languages only), so it is read as no place here too.
  const isForSearch =
    isKnownPlace(markets, { country: '', language }) && isListedForSearch(markets, language);
  if (!isForSearch) return { markets, place: null, head: null };
  // The visitor's country only picks a country's own wording where one exists (legal, prices);
  // with none, the shared page answers.
  const country = countryOfConnection(request, host.cloudflareCountry) ?? '';
  const place: WebsitePlace = { country: country.toLowerCase(), language };
  return { markets, place, head: await host.findHead(address, place) };
}

/**
 * Whether search engines may index a page in this language: English always, any other language
 * only once an open market lists it (the same list the hreflang links come from).
 *
 * @param markets - the markets list
 * @param language - the page's language
 * @returns true when the language is English or listed
 */
function isListedForSearch(markets: WebsiteMarket[], language: string): boolean {
  if (language === plainAddressLanguage) return true;
  return listedLanguagesOf(markets).includes(language);
}

/**
 * The head tags of a website page at its address. The canonical address names only the language and
 * carries no query (no tracking codes, S1-E4-05).
 *
 * @param url - the request's address
 * @param head - the page's head
 * @param site - the site's name, the markets list and the place the address names
 * @returns the tags
 */
function websiteTagsAt(
  url: URL,
  head: WebsiteHead,
  site: { siteName: string; markets: WebsiteMarket[]; place: WebsitePlace },
): string {
  const ownPath = pathWithoutPlace(url.pathname.replace(/\/+$/, '')) || '/';
  // S1-E18-02: a page not yet written in the address's language shows the English words, so it
  // names the plain address as its own; search engines then list the English page once.
  const isTranslated = head.language === site.place.language;
  const listed = listedLanguagesOf(site.markets);
  return websiteHeadTags(head, {
    url: `${url.origin}${pathAtPlace({ country: '', language: head.language }, ownPath)}`,
    siteName: site.siteName,
    origin: url.origin,
    ...(isTranslated ? { alternates: pageAlternates(site.markets, url.origin, ownPath) } : {}),
    ...(listed.length > 0 ? { languages: listed } : {}),
  });
}

/**
 * Answers a request for a website page with the app's page and its head tags.
 *
 * @param request - the incoming request
 * @param host - how to get index.html, the markets and the page's head
 * @returns the page with its tags; noindex for an unknown help address, a language no open
 *   market lists or a hidden page; unchanged for any other address or when the database can't be reached
 */
export async function handleWebsitePage(
  request: Request,
  host: WebsiteHeadHost,
): Promise<Response> {
  // Step 1: the page itself; anything but a website address goes out as it is.
  const page = await host.fetchIndexHtml();
  const url = new URL(request.url);
  const address = parseWebsiteAddress(url.pathname);
  if (address === null || !page.ok) return page;
  const html = await page.text();
  const headers = new Headers(page.headers);
  headers.set('Content-Type', 'text/html; charset=utf-8');
  // The page's text changes, so the static file's length and version tag no longer apply.
  headers.delete('Content-Length');
  headers.delete('ETag');
  // Step 2: the place and the head; when the database can't be reached, the page still loads,
  // unchanged.
  let read: Awaited<ReturnType<typeof readPage>>;
  try {
    read = await readPage(request, address, host);
  } catch {
    console.warn('Website head: the database could not be reached; the page went out as it is.');
    return standInPage(html, page.status, headers);
  }
  // Step 3: no such place, or no live page here (an unknown help or guide address, or no home
  // page yet): 404 and not indexable (S1-E1-13). A home page (or the Guides home) with no content yet at a real
  // place goes out as it is.
  if (read.place === null) return missingPageAnswer(html, headers);
  if (read.head === null) {
    // The Guides home works without its own CMS words too (the app falls back to its title).
    const isHomeOfItsKind = address.kind === 'home_page' || address.kind === 'guides_home';
    if (isHomeOfItsKind) return new Response(html, { status: page.status, headers });
    return missingPageAnswer(html, headers);
  }
  // Step 4: the tags.
  const siteName = siteNameOf(html);
  const head = withFilledWords(read.head, siteName);
  const tags = websiteTagsAt(url, head, { siteName, markets: read.markets, place: read.place });
  if (head.isHidden) headers.set('X-Robots-Tag', 'noindex');
  const titled = withMarkedTitle(
    withLanguage(html, head.language),
    documentTitleOf(head, siteName, titleExtrasOf(address, head.language)),
    siteName,
  );
  const changed = injectIntoHead(titled, null, tags);
  // Step 5: the page's own words as real text in the first HTML (GROWTH-1).
  const withWords = injectIntoRoot(changed, visibleWordsHtml(head.visible, siteName));
  return new Response(withWords, { status: page.status, headers });
}
