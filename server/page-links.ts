/**
 * The links a page shows, as plain HTML in its first answer (S1-E5-35, 26 Dec 2026).
 *
 * Why: the app draws its links only after it has started, so a crawler that runs no JavaScript
 * (Bing's first look, most AI crawlers) found none on the home page, Read or the classics, and so
 * no way from there to a single story. This file writes the same links the screen shows: the top
 * bar's and the footer's, the stories and classic writers of the page's rows, the rows' "View more"
 * pages, and a list's page numbers. There is no list made for crawlers only.
 * How it reaches the page: server/start-data.ts writes the element into the page's last lines, for
 * people and crawlers alike, so the first part of the page never waits for it. It stays out of
 * sight like the page's other first words (index.html), and the app takes it out once it has drawn
 * its own links (src/lib/loading/bootPlaceholder.ts), so nothing on the page moves.
 * What a visitor may see: the stories come from browse_stories(), asked as a visitor with the
 * visitor's country, so ratings, blocks, countries and removed works follow the database's rules.
 * A member who wrote a story is left out: a list doesn't say whether they let search engines list
 * their profile. A classic's writer has a public page of its own.
 * Language: every link keeps the address's language when the page exists in it (localPath()).
 * Who calls it: server/start-data.ts. What it calls: the menus' own lists
 * (src/app/navigation.ts), src/lib/pageNumbers.ts and the locale files through page-texts.ts.
 */
import { footerColumns, linksFor, visitorMenus } from '../src/app/navigation.ts';
import { isAppPagePath } from '../src/lib/appPageLanguages.ts';
import { lastPageOf, pageAddress, pageFromSearch, shownPages } from '../src/lib/pageNumbers.ts';
import { otherListsInOrder, otherListsShown } from '../src/lib/otherListsInOrder.ts';
import { START_LINKS_ELEMENT_ID } from '../src/lib/startDataFormat.ts';
import { isWebsitePagePath, pageLanguageOf, pathAtPlace } from '../src/lib/websitePlace.ts';
import englishCommon from '../src/locales/en/common.json';
import englishDiscovery from '../src/locales/en/discovery.json';
import englishPageNumbers from '../src/locales/en/pageNumbers.json';
import englishWriting from '../src/locales/en/writing.json';
import romanianCommon from '../src/locales/ro/common.json';
import romanianDiscovery from '../src/locales/ro/discovery.json';
import romanianPageNumbers from '../src/locales/ro/pageNumbers.json';
import romanianWriting from '../src/locales/ro/writing.json';

import { escapeHtml } from './link-preview.ts';
import { pageTextsIn } from './page-texts.ts';

/** One link: its address and its words. */
export interface PageLink {
  href: string;
  text: string;
}

/** The page the links are for. */
export interface LinkedPage {
  /** The path without its language and without a slash at the end ("/discover"). */
  path: string;
  /** The language of the address, which every link keeps. */
  language: string;
  /** The address's query ("?page=3"). */
  search: URLSearchParams;
}

/** The answers the page's reads gave, by request (src/lib/startDataFormat.ts). */
export type PageAnswers = Record<string, unknown>;

/** The most stories a row shows (CLAUDE.md rule 20). */
const SHELF_LENGTH = 20;

/** Links of the frame that lead nowhere without an account, so a crawler has no use for them. */
const memberOnlyAddresses: ReadonlySet<string> = new Set(['/write/new', '/class']);

/** A page's words in its language. */
function wordsIn(language: string) {
  return {
    common: pageTextsIn(language, 'common', { en: englishCommon, ro: romanianCommon }),
    discovery: pageTextsIn(language, 'discovery', { en: englishDiscovery, ro: romanianDiscovery }),
    pageNumbers: pageTextsIn(language, 'pageNumbers', {
      en: englishPageNumbers,
      ro: romanianPageNumbers,
    }),
    writing: pageTextsIn(language, 'writing', { en: englishWriting, ro: romanianWriting }),
  };
}

/**
 * A page's address in a language, as the app's own links write it (useWebsiteLink()).
 *
 * @param language - the language of the page the link is on
 * @param path - the plain address ("/discover/c/poetry?page=2")
 * @returns the address with the language in front, or the plain one for a page without a copy in it
 */
export function localPath(language: string, path: string): string {
  const pathOnly = path.split(/[?#]/)[0] ?? path;
  const hasCopy = isWebsitePagePath(path) || isAppPagePath(pathOnly);
  return hasCopy ? pathAtPlace({ country: '', language }, path) : path;
}

/**
 * The text behind a locale key such as "nav.menu.discover".
 *
 * @param texts - the locale file
 * @param key - the key, its parts joined by dots
 * @returns the text, or an empty text for a key that names none
 */
function textAt(texts: object, key: string): string {
  let found: unknown = texts;
  for (const part of key.split('.')) {
    if (typeof found !== 'object' || found === null) return '';
    found = (found as Record<string, unknown>)[part];
  }
  return typeof found === 'string' ? found : '';
}

/**
 * The top bar's and the footer's links, as a visitor sees them.
 *
 * @param language - the page's language
 * @returns the links, the top bar's first
 */
function frameLinks(language: string): PageLink[] {
  const { common } = wordsIn(language);
  const groups = [...visitorMenus, ...footerColumns].map((group) => linksFor(group.links, false));
  return groups
    .flat()
    .filter((link) => !memberOnlyAddresses.has(link.href))
    .map((link) => ({
      href: localPath(language, link.href),
      text: textAt(common, link.labelKey),
    }));
}

/** One story as browse_stories() lists it; only the parts a link needs. */
interface StoryRow {
  slug?: unknown;
  title?: unknown;
  writer?: { display_name?: unknown; classic_author?: { slug?: unknown } | null };
}

/** One page of browse_stories(). */
interface ListAnswer {
  total?: unknown;
  stories?: StoryRow[];
}

/**
 * The lists among a page's answers.
 *
 * @param answers - the page's answers
 * @returns each list's answer, in the order they came
 */
function listAnswers(answers: PageAnswers): ListAnswer[] {
  return Object.entries(answers)
    .filter(([key, answer]) => key.startsWith('rpc/browse_stories ') && answer !== null)
    .map(([, answer]) => answer as ListAnswer);
}

/**
 * One story's links: the story, and its writer when that is a classic writer with a page.
 *
 * @param story - the story's row
 * @param language - the page's language
 * @returns one or two links; none for a row without a title or an address
 */
function storyLinks(story: StoryRow, language: string): PageLink[] {
  if (typeof story.slug !== 'string' || typeof story.title !== 'string') return [];
  const links = [{ href: `/s/${encodeURIComponent(story.slug)}`, text: story.title }];
  const authorSlug = story.writer?.classic_author?.slug;
  const authorName = story.writer?.display_name;
  if (typeof authorSlug === 'string' && typeof authorName === 'string') {
    links.push({
      href: localPath(language, `/authors/${encodeURIComponent(authorSlug)}`),
      text: authorName,
    });
  }
  return links;
}

/**
 * The See all pages the rows of a page lead to.
 *
 * @param kinds - the lists ("popular", "classics")
 * @param language - the page's language
 * @returns one link a list, named as the list's own page is
 */
function seeAllLinks(kinds: readonly string[], language: string): PageLink[] {
  const names: Record<string, unknown> = wordsIn(language).discovery.lists;
  return kinds.flatMap((kind) => {
    const text = names[kind];
    return typeof text === 'string'
      ? [{ href: localPath(language, `/discover/all/${kind}`), text }]
      : [];
  });
}

/**
 * Read's category rows: one link to each category's page.
 *
 * @param answers - the page's answers, the categories table's among them
 * @param language - the page's language
 * @returns the links in the table's order
 */
function categoryLinks(answers: PageAnswers, language: string): PageLink[] {
  const names: Record<string, string | undefined> = wordsIn(language).writing.categories;
  const rows = Object.entries(answers).find(([key]) => key.startsWith('categories '))?.[1];
  if (!Array.isArray(rows)) return [];
  return (rows as { slug?: unknown }[]).flatMap(({ slug }) => {
    const text = typeof slug === 'string' ? names[slug] : undefined;
    if (text === undefined) return [];
    return [{ href: localPath(language, `/discover/c/${String(slug)}`), text }];
  });
}

/** A list's own page with its page numbers: a named list, a category, genre, mood or tag. */
const listPagePattern = /^\/discover\/(?:all|c|g|m|t)\/[^/]+$/;

/**
 * A list page's own links: its page numbers and, beside a named list, the other lists.
 *
 * @param page - the page
 * @param answers - its answers; the list's own is the only one
 * @returns the links; no page numbers while a filter narrows the list
 */
function listPageLinks(page: LinkedPage, answers: PageAnswers): PageLink[] {
  const { path, language, search } = page;
  const kind = /^\/discover\/all\/(.+)$/.exec(path)?.[1];
  const others = kind === undefined ? [] : otherListsInOrder.filter((other) => other !== kind);
  const total = listAnswers(answers)[0]?.total;
  const current = pageFromSearch(search);
  const words = wordsIn(language).pageNumbers;
  const numbers =
    typeof total === 'number' && current !== null ? shownPages(current, lastPageOf(total)) : [];
  return [
    ...numbers.map((number) => ({
      href: localPath(language, pageAddress(path, number)),
      text: words.page.replace('{{number}}', String(number)),
    })),
    // The box beside a named list shows three of the other lists (OtherLists.tsx).
    ...seeAllLinks(others.slice(0, otherListsShown), language),
  ];
}

/**
 * The links of one page besides its frame's and its stories'.
 *
 * @param page - the page
 * @param answers - its answers
 * @returns the links; none for a page without rows or a list
 */
function ownLinks(page: LinkedPage, answers: PageAnswers): PageLink[] {
  const { path, language } = page;
  // Trending's "View more" opens the popular list (listAddress()).
  if (path === '/') return seeAllLinks(['popular', 'completed'], language);
  if (path === '/discover') {
    return [
      ...seeAllLinks(['popular', 'classics', 'rising'], language),
      ...categoryLinks(answers, language),
    ];
  }
  // The shelves' "View more" opens this list with a filter; the plain list is its one address in
  // search (its canonical link), so the link names that one.
  if (path === '/classics') return seeAllLinks(['classics'], language);
  return listPagePattern.test(path) ? listPageLinks(page, answers) : [];
}

/**
 * Every link of a page: its own first, then its stories and writers, then the frame's.
 *
 * @param page - the page
 * @param answers - the answers its reads gave so far; a row that came too late is left out
 * @returns the links, each address once, none without words
 */
export function pageLinks(page: LinkedPage, answers: PageAnswers): PageLink[] {
  const stories = listAnswers(answers).flatMap((list) =>
    (list.stories ?? []).slice(0, SHELF_LENGTH),
  );
  const links = [
    ...ownLinks(page, answers),
    ...stories.flatMap((story) => storyLinks(story, page.language)),
    ...frameLinks(page.language),
  ];
  const seen = new Set<string>();
  return links.filter(({ href, text }) => {
    if (text.trim() === '' || seen.has(href)) return false;
    seen.add(href);
    return true;
  });
}

/**
 * The page behind an address, for pageLinks().
 *
 * @param url - the page's address
 * @param path - its path without the language
 * @returns the page
 */
export function linkedPageOf(url: URL, path: string): LinkedPage {
  return {
    path: path.replace(/\/+$/, '') || '/',
    language: pageLanguageOf(url.pathname),
    search: url.searchParams,
  };
}

/**
 * The element that holds a page's links.
 *
 * @param links - the links
 * @returns the element's HTML
 */
export function pageLinksHtml(links: readonly PageLink[]): string {
  const items = links
    .map(({ href, text }) => `<li><a href="${escapeHtml(href)}">${escapeHtml(text)}</a></li>`)
    .join('');
  return `<nav id="${START_LINKS_ELEMENT_ID}"><ul>${items}</ul></nav>\n  `;
}
