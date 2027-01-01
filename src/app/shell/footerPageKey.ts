/**
 * footerPageKey: which page summary the footer shows for an address (FOOTER-SEO-1; Robert,
 * 19 Dec 2026, 14:54 UTC: the footer's words for search engines must be long again and change
 * on every page). The words themselves are in src/locales/<language>/footerPages.json, written
 * by the SEO thread ("SEO: footer page summaries for every page").
 *
 * How it reads an address: the language in front comes off first (/ro/discover is Discover,
 * LANG-2), then the page's own path picks its row. Story pages and the reader keep their own
 * statement (StoryFooterAbout, CALM-9s), so they get "story" and never a row from here.
 * A page this file doesn't know gets the fallback row.
 * Who uses it: FooterPageSummary (footerPageKeyFor, footerRowToShow, then footerRowForMoment). What
 * it calls: pathWithoutPlace (src/lib/websitePlace.ts), isStoryStatementPath and isEarlyMemberOfferOpen.
 */
import { isEarlyMemberOfferOpen } from '@/features/auth/lib/earlyMemberOffer';
import { pathWithoutPlace } from '@/lib/websitePlace';

import type { FooterPageValues } from './footerPageContext';
import { isStoryStatementPath } from './footerStoryPath';

/** The rows in footerPages.json, one per page (the SEO doc's table). */
export type FooterPageKey =
  | 'home'
  | 'read'
  | 'discover'
  | 'list'
  | 'savedSearch'
  | 'classics'
  | 'poetry'
  | 'guides'
  | 'guide'
  | 'write'
  | 'sampleAtlas'
  | 'together'
  | 'forums'
  | 'thread'
  | 'spaces'
  | 'classes'
  | 'plans'
  | 'plansWithOffer'
  | 'search'
  | 'profile'
  | 'series'
  | 'about'
  | 'help'
  | 'helpPage'
  | 'contact'
  | 'report'
  | 'terms'
  | 'privacy'
  | 'guidelines'
  | 'accessibility'
  | 'join'
  | 'logIn'
  | 'fallback'
  | 'hub'
  | 'library'
  | 'inbox'
  | 'desk'
  | 'startStory'
  | 'editor'
  | 'chapters'
  | 'storySettings'
  | 'languages'
  | 'comments'
  | 'atlas'
  | 'newThread'
  | 'newSpace'
  | 'joinClass'
  | 'classSpace'
  | 'settings'
  | 'finishAccount'
  | 'support'
  | 'reports'
  | 'certificates';

/** What the footer shows: a row, or "story" for the pages that carry the story statement. */
export type FooterPageChoice = FooterPageKey | 'story';

/** Pages whose whole address picks the row (after the language comes off). */
const exactPages: Readonly<Record<string, FooterPageKey>> = {
  '/hub': 'hub',
  '/legal': 'terms',
  '/inbox': 'inbox',
  '/c/read': 'read',
  '/c/write': 'write',
  '/c/together': 'together',
  '/c/classes': 'classes',
  // The live Classes page is at /c/teachers (S1-E11-58).
  '/c/teachers': 'classes',
  '/c/plans': 'plans',
  '/c/about': 'about',
  '/about': 'about',
  '/discover': 'discover',
  '/discover/c/poetry': 'poetry',
  '/classics': 'classics',
  '/guides': 'guides',
  '/forums': 'forums',
  '/forums/search': 'forums',
  '/forums/new': 'newThread',
  '/spaces': 'spaces',
  // The prompts are a way to start writing (S1-E11-107).
  '/prompts': 'write',
  // So are the names for characters (S1-E3-28); the pages under it are in the patterns below.
  '/character-names': 'write',
  '/character-last-names': 'write',
  '/spaces/new': 'newSpace',
  '/search': 'search',
  '/help': 'help',
  '/contact': 'contact',
  '/report': 'report',
  '/legal/terms': 'terms',
  '/legal/privacy': 'privacy',
  '/legal/guidelines': 'guidelines',
  '/legal/accessibility': 'accessibility',
  '/sign-up': 'join',
  '/sign-in': 'logIn',
  '/write': 'desk',
  '/write/new': 'startStory',
  '/write/comments': 'comments',
  '/finish-account': 'finishAccount',
  '/my-reports': 'reports',
};

/** Pages picked by the start of their address, checked in this order (the first match wins). */
const pagePatterns: ReadonlyArray<readonly [RegExp, FooterPageKey]> = [
  // A story's shared plan (S1-E17-33); a story's other pages are answered before this list.
  [/^\/s\/[^/]+\/atlas\//, 'sampleAtlas'],
  [/^\/hub\//, 'hub'],
  // The page of a classic writer (S1-E5-17).
  [/^\/authors\/[^/]+/, 'classics'],
  [/^\/character-(?:last-)?names\/[^/]+/, 'write'],
  [/^\/prompts\/[^/]+/, 'write'],
  [/^\/discover\/(c|t|g|m|all)\/[^/]+$/, 'list'],
  [/^\/discover\/[^/]+\/[^/]+(\/[^/]+)?$/, 'savedSearch'],
  [/^\/guides\/.+/, 'guide'],
  [/^\/forums\/[^/]+\/new$/, 'newThread'],
  [/^\/forums\/[^/]+\/\d+/, 'thread'],
  [/^\/forums\/[^/]+$/, 'forums'],
  [/^\/class(\/|$)/, 'joinClass'],
  [/^\/u\/[^/]+/, 'profile'],
  // A space; a class space's page asks for its own row (useFooterPageValues, key classSpace).
  [/^\/spaces\/[^/]+/, 'spaces'],
  [/^\/series\/[^/]+/, 'series'],
  [/^\/help\/.+/, 'helpPage'],
  [/^\/library(\/|$)/, 'library'],
  [/^\/(inbox|notifications|messages)(\/|$)/, 'inbox'],
  [/^\/write\/s\/[^/]+\/c\//, 'editor'],
  [/^\/write\/s\/[^/]+\/chapters/, 'chapters'],
  [/^\/write\/s\/[^/]+\/settings/, 'storySettings'],
  [/^\/write\/s\/[^/]+\/(languages|translate)/, 'languages'],
  [/^\/plan(\/|$)/, 'atlas'],
  [/^\/settings(\/|$)/, 'settings'],
  [/^\/support(\/|$)/, 'support'],
  [/^\/certificates(\/|$)/, 'certificates'],
];

/**
 * Picks the footer's row for an address.
 *
 * @param pathname - the page's path, with or without a language in front ("/ro/discover")
 * @param isSignedIn - true for a member: the home address is the Hub for them, the home page for
 *   a visitor
 * @returns the row's key, "story" for a story page or the reader, or "fallback"
 */
export function footerPageKeyFor(pathname: string, isSignedIn: boolean): FooterPageChoice {
  // Step 1: the page's own path, without the language or a closing slash.
  const ownPath = pathWithoutPlace(pathname).replace(/(.)\/+$/, '$1');
  // Step 2: the home address depends on who is reading.
  if (ownPath === '/') return isSignedIn ? 'hub' : 'home';
  // Step 3: a story's page and the reader keep the story statement (CALM-9s).
  if (isStoryStatementPath(ownPath)) return 'story';
  // Step 4: a whole address, then the start of one.
  const exact = exactPages[ownPath];
  if (exact !== undefined) return exact;
  for (const [pattern, key] of pagePatterns) {
    if (pattern.test(ownPath)) return key;
  }
  return 'fallback';
}

/**
 * The rows that name something on the page, the words each needs, and the row shown while those
 * words are missing (the page's data still loading, or a page under the same address with no such
 * thing, such as a guides area under /guides/…).
 */
const rowsWithPlaceholders: Partial<
  Record<FooterPageKey, { needs: readonly string[]; otherwise: FooterPageKey }>
> = {
  list: { needs: ['listName'], otherwise: 'discover' },
  savedSearch: { needs: ['searchName'], otherwise: 'discover' },
  guide: { needs: ['guideTitle', 'guideAuthor'], otherwise: 'guides' },
  sampleAtlas: { needs: ['title'], otherwise: 'fallback' },
  thread: { needs: ['threadTitle', 'forumName'], otherwise: 'forums' },
  profile: { needs: ['name'], otherwise: 'fallback' },
  series: { needs: ['seriesTitle'], otherwise: 'fallback' },
  helpPage: { needs: ['articleTitle'], otherwise: 'help' },
};

/**
 * Picks the row to show: the page's own choice, else the address's, then a row without
 * placeholders when the page hasn't given the words its row needs.
 *
 * @param addressKey - the row the address picks
 * @param pageValues - what the page gave, or null
 * @returns the row's key
 */
export function footerRowToShow(
  addressKey: FooterPageKey,
  pageValues: FooterPageValues | null,
): FooterPageKey {
  const key = pageValues?.key ?? addressKey;
  const placeholders = rowsWithPlaceholders[key];
  if (placeholders === undefined) return key;
  const values = pageValues?.values ?? {};
  const hasEveryWord = placeholders.needs.every((name) => (values[name] ?? '').trim() !== '');
  return hasEveryWord ? key : placeholders.otherwise;
}

/**
 * The Plans page names the early-member offer while it runs (S1-E20-18): its row with the offer
 * until 31 January 2027, and the row without it from 1 February, 00:00 Romanian time.
 *
 * @param key - the row the page shows
 * @param now - the current moment
 * @returns the row's key for that moment; every other row stays as it is
 */
export function footerRowForMoment(key: FooterPageKey, now: Date): FooterPageKey {
  return key === 'plans' && isEarlyMemberOfferOpen(now) ? 'plansWithOffer' : key;
}
