/**
 * searchFilters: the results page's tab, filters and sort, read from and written to the address
 * (user story 1.8, board A08-SearchResults).
 *
 * The address keeps everything, so a search can be shared and Back works: ?q= the term, ?in= the
 * tab (stories when missing), and for stories ?sort=, ?mood=, ?status=, ?language=, ?rating= and
 * ?length= as the See all page uses them (listAddresses.ts); ?exact=1 keeps the words as typed, uncorrected
 * (SEARCH-2a). Kept apart from the components so a component file exports only
 * components.
 * Who uses it: SearchResults, SearchStoriesTab and SearchFilterFields.
 * What it calls: requestFromAddress() and listAddress() for the story list's own address rules.
 */
import type { ListRequest, SortOrder } from '@/features/discovery/api/storyLists';
import { listAddress, requestFromAddress } from '@/features/discovery/lib/listAddresses';

/** The results tabs, in the order board A08 draws them. */
export const searchTabs = ['stories', 'writers', 'together', 'spaces'] as const;

/** One results tab. */
export type SearchTab = (typeof searchTabs)[number];

/** The sorts board A08 offers: Best match, Most read and Newest chapter. */
export const searchSorts: readonly SortOrder[] = ['relevance', 'popular', 'updated'];

/**
 * The address flag "Search for … instead" sets, so the page keeps the words as typed and corrects
 * nothing (SEARCH-2a, board A08c).
 */
export const exactParam = 'exact';

/**
 * The tab the address asks for; anything else is Stories.
 *
 * @param params - the address's query string
 * @returns the tab
 */
export function tabFrom(params: URLSearchParams): SearchTab {
  const asked = params.get('in');
  return searchTabs.find((tab) => tab === asked) ?? 'stories';
}

/**
 * The story list for this term and the address's filters.
 *
 * @param term - the search term
 * @param params - the address's query string
 * @returns the search list request
 */
export function storiesRequest(term: string, params: URLSearchParams): ListRequest {
  return requestFromAddress('search', term, params);
}

/**
 * The sort in use: the address's, else Best match.
 *
 * @param request - the search list
 * @returns the sort
 */
export function sortInUse(request: ListRequest): SortOrder {
  return request.sortOrder ?? 'relevance';
}

/**
 * How many filters are on, for "Filter and sort · 1" (the sort is not a filter).
 *
 * @param request - the search list
 * @returns 0 to 5
 */
export function filtersOn(request: ListRequest): number {
  // Mood, Status, Language, Rating and Length each count once when set (an unset one is null or
  // missing); the sort is an order, not a filter.
  const filters = [
    request.moodSlug,
    request.completion,
    request.languageCode,
    request.storyRating,
    request.storyLength,
  ];
  return filters.filter((filter) => filter !== null && filter !== undefined).length;
}

/**
 * The same search with every filter that filtersOn() counts taken off, for Clear filters. The
 * sort stays: it is an order, not a filter.
 *
 * @param request - the search list
 * @returns the list without its filters
 */
export function withoutFilters(request: ListRequest): ListRequest {
  return {
    ...request,
    moodSlug: null,
    completion: null,
    languageCode: null,
    storyRating: null,
    storyLength: null,
  };
}

/**
 * The query string for a new set of filters, keeping the tab.
 *
 * @param next - the search list with its new filters
 * @param tab - the tab on screen
 * @param isExact - whether the reader asked for the words as typed ("Search for … instead")
 * @returns the query string to put in the address
 */
export function paramsFor(next: ListRequest, tab: SearchTab, isExact = false): URLSearchParams {
  // Step 1: the See all address already writes q, sort, mood, status, language, rating and
  // length by its own rules.
  // Only the part after "?" is wanted, so no host is needed to read it.
  const address = listAddress(next);
  const queryStart = address.indexOf('?');
  const params = new URLSearchParams(queryStart === -1 ? '' : address.slice(queryStart + 1));
  // Step 2: "Best match" is the page's own order, so it stays out of the address.
  if (params.get('sort') === 'relevance') params.delete('sort');
  // Step 3: the tab, unless it is the first one.
  if (tab !== 'stories') params.set('in', tab);
  // Step 4: a new filter keeps "the words as typed", so the search isn't corrected again.
  if (isExact) params.set(exactParam, '1');
  return params;
}

/**
 * The query string for another tab, keeping the term and the filters.
 *
 * @param params - the address's query string now
 * @param tab - the tab chosen
 * @returns the new query string
 */
export function paramsForTab(params: URLSearchParams, tab: SearchTab): URLSearchParams {
  const next = new URLSearchParams(params);
  if (tab === 'stories') next.delete('in');
  else next.set('in', tab);
  return next;
}

/** What the page does with a suggestion (SEARCH-2a). */
export type SearchCorrection =
  /** The typed search found no story: show the corrected search's results (board A08c). */
  | 'replace'
  /** The typed search found stories: offer "Did you mean …?" above them (board A08b). */
  | 'offer';

/** What decides the correction. */
export interface CorrectionInputs {
  /** The corrected search, or null when there is none. */
  suggestion: string | null;
  /** How many stories the typed search found, or null while it loads. */
  typedTotal: number | null;
  /** The address's query string. */
  params: URLSearchParams;
}

/**
 * Whether and how the page corrects a search.
 *
 * @param inputs - the suggestion, the typed search's count and the address
 * @returns 'replace', 'offer', or null for no correction
 */
export function correctionFor({
  suggestion,
  typedTotal,
  params,
}: CorrectionInputs): SearchCorrection | null {
  // Step 1: no suggestion, or the stories still loading: nothing to say yet.
  if (suggestion === null || typedTotal === null) return null;
  // Step 2: the reader asked for the words as typed, so the page only offers the suggestion.
  if (params.get(exactParam) === '1') return 'offer';
  // Step 3: nothing found as typed: the corrected results take the typed search's place.
  return typedTotal === 0 ? 'replace' : 'offer';
}

/**
 * The query string for "Search for … instead": the same search, words as typed, corrected never.
 *
 * @param params - the address's query string now
 * @returns the new query string
 */
export function paramsKeepingTypedTerm(params: URLSearchParams): URLSearchParams {
  const next = new URLSearchParams(params);
  next.set(exactParam, '1');
  return next;
}

/**
 * The query string for "Did you mean …?": the corrected words, keeping the tab and the filters.
 *
 * @param params - the address's query string now
 * @param suggestion - the corrected search
 * @returns the new query string
 */
export function paramsForSuggestion(params: URLSearchParams, suggestion: string): URLSearchParams {
  const next = new URLSearchParams(params);
  next.set('q', suggestion);
  next.delete(exactParam);
  return next;
}
