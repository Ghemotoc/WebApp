/**
 * The writing guides' search and share head, drawn on the server (stories GUIDES-2 and GUIDES-3).
 *
 * What it is for: the Guides home, each area, each guide and each author page get the same kind of
 * head as a help page (title, description, canonical, hreflang, Open Graph), written into the first
 * HTML so search engines read it without running the app. A guide page also carries Article and
 * BreadcrumbList structured data naming its real author and linking their author page; no HowTo or
 * FAQPage, because Google no longer shows those (spec "Guides", 28 Nov 2026).
 * Who calls it: server/website-head.ts (parseWebsiteAddress and fetchWebsiteHead) for any address
 * under "/guides" (English) or "/<language>/guides" (LANG-1).
 * What it calls: the Supabase REST endpoints /rest/v1/rpc/website_content and, for the one guide a page
 * shows, guide_by_address (S1-E5-42), with the public anon key. Both return only live versions and
 * never a guide's review date (GUIDES-1).
 * Never logged: the request, the visitor or any page text (CLAUDE.md rule 12).
 */
import type { DatabaseSettings } from './link-preview.ts';
import {
  plainWordsOf,
  shortenedAtWord,
  textOf,
  WEBSITE_DESCRIPTION_LONGEST,
  withSearchFields,
} from '../src/lib/searchWords';
import { pathAtPlace, placeOfPath, type WebsitePlace } from '../src/lib/websitePlace';
import { readForPage } from './page-read.ts';
import type { VisibleWords, WebsiteHead } from './website-head.ts';

/** A guides address: the Guides home, an area, a guide under its area or an author. */
export type GuideAddress =
  | { kind: 'guides_home' }
  | { kind: 'guide_area'; entryKey: string }
  | { kind: 'guide'; areaKey: string; entryKey: string }
  | { kind: 'guide_author'; entryKey: string };

/** The structured data of one guide, with paths still without a country and language. */
export interface GuideArticleData {
  headline: string;
  description: string;
  language: string;
  /** The day this version went live ("YYYY-MM-DD"). */
  modifiedOn: string;
  author: { name: string; path: string } | null;
  /** The trail from the Guides home (when it has a title) to the guide itself. */
  crumbs: { name: string; path: string }[];
}

/** Entry addresses: the same pattern as every CMS entry key (entryKeySchema). */
const entryKeyPattern = /^[a-z0-9][a-z0-9-]{0,59}$/;

/** One row of website_content() or guide_by_address() as the REST endpoint answers it. */
interface LiveRow {
  entry_key: string;
  language_code: string;
  content: Record<string, unknown>;
  show_from: string;
}

/**
 * Reads the parts of a path after "guides".
 *
 * @param parts - for example [], ["characters"], ["start", "how-to-start-a-story"] or
 *   ["authors", "robert"]
 * @returns the address, or null for any other shape
 */
export function parseGuideAddress(parts: readonly string[]): GuideAddress | null {
  // Step 1: the Guides home.
  if (parts.length === 0) return { kind: 'guides_home' };
  // Step 2: every part must look like an entry key.
  if (!parts.every((part) => entryKeyPattern.test(part))) return null;
  const [first = '', second = ''] = parts;
  // Step 3: an author, an area or a guide under its area.
  if (parts.length === 2 && first === 'authors') return { kind: 'guide_author', entryKey: second };
  if (parts.length === 1) return { kind: 'guide_area', entryKey: first };
  if (parts.length === 2) return { kind: 'guide', areaKey: first, entryKey: second };
  return null;
}

/**
 * Asks one database function for live entries at a place.
 *
 * @param settings - the Supabase address and public anon key
 * @param functionName - "website_content" or "guide_by_address"
 * @param wanted - which entries: the kind, or the guide's address
 * @param place - the country and language
 * @returns the rows
 * Errors: throws when the database answers with an error or can't be reached.
 */
async function askDatabase(
  settings: DatabaseSettings,
  functionName: 'website_content' | 'guide_by_address',
  wanted: Record<string, string>,
  place: WebsitePlace,
): Promise<LiveRow[]> {
  const response = await readForPage(
    settings,
    `${settings.supabaseUrl}/rest/v1/rpc/${functionName}`,
    {
      method: 'POST',
      headers: {
        apikey: settings.anonKey,
        Authorization: `Bearer ${settings.anonKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        ...wanted,
        visitor_country: place.country.toUpperCase(),
        wanted_language: place.language,
      }),
    },
  );
  if (!response.ok) throw new Error(`${functionName} answered ${response.status}`);
  return (await response.json()) as LiveRow[];
}

/** The live guide areas or authors at a place. */
function readLive(
  settings: DatabaseSettings,
  kind: 'guide_area' | 'guide_author',
  place: WebsitePlace,
): Promise<LiveRow[]> {
  return askDatabase(settings, 'website_content', { wanted_kind: kind }, place);
}

/**
 * A head from a title, a description source and the page's own visible words.
 *
 * @param row - the live entry
 * @param ownWords - the page's own title and description (before staff's search fields)
 * @param visible - the words to write into the first HTML
 * @returns the head
 */
function headOf(
  row: LiveRow,
  ownWords: { title: string; description: string },
  visible: VisibleWords | undefined,
): WebsiteHead {
  // Staff's search fields win where they are filled (S1-E11-37); the tab shows the search title,
  // or the heading, and documentTitleOf() puts the site's name last.
  const words = withSearchFields(row.content.search, {
    title: ownWords.title,
    description: shortenedAtWord(ownWords.description, WEBSITE_DESCRIPTION_LONGEST),
  });
  return {
    title: words.title,
    tabTitle: words.title,
    description: words.description,
    language: row.language_code,
    isHidden: words.isHidden,
    homeExtras: null,
    visible,
  };
}

/**
 * The words a guide shows, as plain text: its answer line, intro and steps.
 *
 * @param content - the guide's content
 * @returns the paragraphs
 */
function guideParagraphs(content: Record<string, unknown>): string[] {
  const steps = Array.isArray(content.steps) ? content.steps : [];
  const stepWords = steps.map((step: unknown) => {
    const { heading, body } = (typeof step === 'object' && step !== null ? step : {}) as {
      heading?: unknown;
      body?: unknown;
    };
    return [textOf(heading), plainWordsOf(textOf(body))].filter((part) => part !== '').join(' ');
  });
  const paragraphs = [
    textOf(content.subtitle) || textOf(content.summary),
    plainWordsOf(textOf(content.intro)),
    ...stepWords,
  ];
  return paragraphs.filter((paragraph) => paragraph !== '');
}

/**
 * The head of one guide, with its structured data.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the guide's area and address
 * @param place - the country and language
 * @returns the head, or null when there is no live guide at that address
 */
async function guideHead(
  settings: DatabaseSettings,
  address: { areaKey: string; entryKey: string },
  place: WebsitePlace,
): Promise<WebsiteHead | null> {
  // Step 1: the guide, its area and its author, read together.
  const [[row], areas, authors] = await Promise.all([
    askDatabase(settings, 'guide_by_address', { guide_address: address.entryKey }, place),
    readLive(settings, 'guide_area', place),
    readLive(settings, 'guide_author', place),
  ]);
  const area = areas.find((candidate) => candidate.entry_key === address.areaKey);
  // Step 2: a guide shows only under its own live area, as on the page itself.
  if (row === undefined || area === undefined || textOf(row.content.area) !== address.areaKey) {
    return null;
  }
  const title = textOf(row.content.title);
  const head = headOf(
    row,
    { title, description: textOf(row.content.summary) },
    title === '' ? undefined : { heading: title, paragraphs: guideParagraphs(row.content) },
  );
  // Step 3: the structured data: the real author and the trail (GUIDES-3).
  const author = authors.find((candidate) => candidate.entry_key === textOf(row.content.author));
  const home = areas.find((candidate) => candidate.entry_key === 'home');
  const homeTitle = home === undefined ? '' : textOf(home.content.title);
  const crumbs = [
    ...(homeTitle === '' ? [] : [{ name: homeTitle, path: '/guides' }]),
    { name: textOf(area.content.title), path: `/guides/${address.areaKey}` },
    { name: title, path: `/guides/${address.areaKey}/${address.entryKey}` },
  ];
  head.article = {
    headline: title,
    description: head.description,
    language: row.language_code,
    modifiedOn: row.show_from,
    author:
      author === undefined
        ? null
        : { name: textOf(author.content.name), path: `/guides/authors/${author.entry_key}` },
    crumbs,
  };
  return head;
}

/**
 * The head of the Guides home, an area or an author: one entry of one kind.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - which page
 * @param place - the country and language
 * @returns the head, or null when the entry isn't live
 */
async function entryHead(
  settings: DatabaseSettings,
  address: Exclude<GuideAddress, { kind: 'guide' }>,
  place: WebsitePlace,
): Promise<WebsiteHead | null> {
  // Step 1: the Guides home's words are the area entry "home"; an author is a guide_author entry.
  const kind = address.kind === 'guide_author' ? 'guide_author' : 'guide_area';
  const wantedKey = address.kind === 'guides_home' ? 'home' : address.entryKey;
  const rows = await readLive(settings, kind, place);
  const row = rows.find((candidate) => candidate.entry_key === wantedKey);
  if (row === undefined) return null;
  // Step 2: an author's page is their name and bio; an area's (and the home's) its title and line.
  const title = textOf(kind === 'guide_author' ? row.content.name : row.content.title);
  const line = textOf(kind === 'guide_author' ? row.content.bio : row.content.summary);
  return headOf(
    row,
    { title, description: line },
    title === '' ? undefined : { heading: title, paragraphs: line === '' ? [] : [line] },
  );
}

/**
 * Asks the database for a guides page's head.
 *
 * @param settings - the Supabase address and public anon key
 * @param address - the guides page
 * @param place - the country and language to read it in
 * @returns the head, or null when there is no live page at that address
 * Errors: throws when the database answers with an error or can't be reached.
 */
export function fetchGuideHead(
  settings: DatabaseSettings,
  address: GuideAddress,
  place: WebsitePlace,
): Promise<WebsiteHead | null> {
  if (address.kind === 'guide') return guideHead(settings, address, place);
  return entryHead(settings, address, place);
}

/**
 * The guide's Article and BreadcrumbList data as one JSON-LD script (GUIDES-3).
 *
 * @param article - the guide's data, paths without a place
 * @param page - the page's own address, the site's origin, name and logo
 * @returns the script tag
 */
export function guideStructuredDataTag(
  article: GuideArticleData,
  page: { url: string; origin: string; siteName: string; logo: string },
): string {
  // Step 1: every path at the page's own country and language.
  const place = placeOfPath(new URL(page.url).pathname);
  const urlOf = (path: string) =>
    `${page.origin}${place === null ? path : pathAtPlace(place, path)}`;
  // Step 2: the article, credited to a real person with an author page.
  const articleData: Record<string, unknown> = {
    '@type': 'Article',
    headline: article.headline,
    description: article.description,
    inLanguage: article.language,
    // The database keeps the live version's day only, so both dates are that day for now.
    datePublished: article.modifiedOn,
    dateModified: article.modifiedOn,
    mainEntityOfPage: page.url,
    publisher: { '@type': 'Organization', name: page.siteName, logo: page.logo },
  };
  if (article.author !== null) {
    articleData.author = {
      '@type': 'Person',
      name: article.author.name,
      url: urlOf(article.author.path),
    };
  }
  // Step 3: the trail, numbered from 1.
  const trail = {
    '@type': 'BreadcrumbList',
    itemListElement: article.crumbs.map((crumb, index) => ({
      '@type': 'ListItem',
      position: index + 1,
      name: crumb.name,
      item: urlOf(crumb.path),
    })),
  };
  const data = { '@context': 'https://schema.org', '@graph': [articleData, trail] };
  // "<" is written as <, so nothing in a title can close the script element.
  const json = JSON.stringify(data).replaceAll('<', '\\u003c');
  return `<script type="application/ld+json">${json}</script>`;
}
