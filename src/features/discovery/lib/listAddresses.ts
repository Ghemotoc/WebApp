/**
 * The address of every story list, and the list behind an address (stories S1-E5-01, S1-E5-09).
 *
 * Every See all page has its own address with its filters and sort in the query string, so a list
 * can be shared and opens the same for the next person (S1-E5-09, fourth criterion):
 *   /discover/all/<popular|rising|shared|updated|new|completed|following|picked|classics>   the Discover shelves
 *   /discover/c/<category>                            a category page
 *   /discover/t/<tag>                                 a tag page
 *   /discover/g/<genre>                               a genre page (SEO-FIX-6; the popular list,
 *                                                     its genre fixed by the path)
 *   /discover/m/<mood>                                a mood page (MOODS-3; the same, for a mood)
 *   /u/<username>/stories                             a writer's stories (from the profile)
 *   /search/stories?q=<term>                          the stories a search finds (S1-E5-04)
 *   /library/<reading|saved|finished>                 one shelf of the reader's library (S1-E4-03)
 *   /u/<username>/library                             someone's library, from their profile (S1-E13-01)
 *   /library/lists/<list ID>                          one reading list (GAPS-6; its own page, ReadingListPage)
 * and ?category=…&status=…&language=…&sort=… for the filters, plus ?rating=… and ?length=… on the
 * search results (user story 1.8), ?genre=… (S1-E3-01) and ?mood=… (MOODS-2).
 * Who uses it: DiscoverPage (each shelf's "View more"), StoryListPage, StoryFactChips (the category box), the story
 * page's tags.
 */
import {
  storyRatingReasons,
  storyRatings,
  type StoryRating,
  type StoryRatingReason,
} from '@/schemas/storyRatings';
import { everyLanguage } from '@/lib/storyListQuestion';

import {
  everywhereRanking,
  storyLengths,
  type CompletionStatus,
  type ListKind,
  type ListRequest,
  type SortOrder,
  type StoryLength,
} from '../api/storyLists';

/** The lists Discover links to under /discover/all/. */
export const discoverListKinds: readonly ListKind[] = [
  'popular',
  'rising',
  'shared',
  'updated',
  'new',
  'completed',
  'following',
  'picked',
  'classics',
  // COOK-4e: the Cookbooks and guides shelf's See all page (/discover/all/cookbooks).
  'cookbooks',
];

/**
 * The sort choices, in the order the drop-down shows them (S1-E5-02, first criterion): Popular
 * first, because it is the default (S1-E5-03).
 */
export const sortOrders: readonly SortOrder[] = [
  'popular',
  'updated',
  'newest',
  'oldest',
  'title_az',
  'title_za',
  'writer',
];

/**
 * The sorts a list's drop-down offers: search adds "Best match" first (S1-E5-04) and "Most
 * shared this week" adds "Most shared this week" first (IDEAS-1e); the database refuses each on
 * any other list.
 *
 * @param kind - which list
 * @returns the sorts, in the drop-down's order
 */
export function sortChoicesFor(kind: ListKind): readonly SortOrder[] {
  if (kind === 'search') return ['relevance', ...sortOrders];
  // IDEAS-1e: "Most shared this week" adds its own order first, which no other list accepts.
  if (kind === 'shared') return ['shared', ...sortOrders];
  return sortOrders;
}

/**
 * Writes the Rating, Length, Genre and Mood filters into a list's query string, when set (user
 * story 1.8, board A08; the genre from S1-E3-01; the mood from MOODS-2).
 *
 * @param query - the query string being built; changed in place
 * @param request - the list
 */
function setRangeFilters(query: URLSearchParams, request: ListRequest): void {
  if (request.storyRating != null) query.set('rating', request.storyRating);
  if (request.storyLength != null) query.set('length', request.storyLength);
  // S1-E3-01: the Genre filter.
  if (request.genreSlug != null) query.set('genre', request.genreSlug);
  // MOODS-2: the Mood filter.
  if (request.moodSlug != null) query.set('mood', request.moodSlug);
  setReaderChoices(query, request);
}

/**
 * Writes "Ratings up to" and "Leave out" into a list's query string, when set (user story 1.5,
 * board A05): ?upto=13_plus and ?without=drugs,self_harm.
 *
 * @param query - the query string being built; changed in place
 * @param request - the list
 */
function setReaderChoices(query: URLSearchParams, request: ListRequest): void {
  if (request.highestRating != null) query.set('upto', request.highestRating);
  if (request.leftOutLabels !== undefined && request.leftOutLabels.length > 0) {
    query.set('without', request.leftOutLabels.join(','));
  }
}

/**
 * The query string of a list's address: the search term, the filters and the sort.
 *
 * @param request - the list
 * @returns the query parts
 */
function listQuery(request: ListRequest): URLSearchParams {
  const query = new URLSearchParams();
  if (request.kind === 'search') query.set('q', request.key ?? '');
  if (request.categorySlug !== null) query.set('category', request.categorySlug);
  if (request.completion !== null) query.set('status', request.completion);
  if (request.languageCode !== null) query.set('language', request.languageCode);
  if (request.sortOrder !== null) query.set('sort', request.sortOrder);
  setRangeFilters(query, request);
  // MARKETS-2d: "Popular in", on the popular list only.
  if (request.kind === 'popular' && request.popularIn != null)
    query.set('country', request.popularIn);
  return query;
}

/**
 * The page that lists every story of a list (its See all page).
 *
 * @param request - the list and its filters
 * @returns the address, with the filters that are set
 */
export function listAddress(request: ListRequest): string {
  // Step 1: the path names the list.
  const key = encodeURIComponent(request.key ?? '');
  const paths: Record<ListKind, string> = {
    popular: '/discover/all/popular',
    // AUDIT-2: Trending has no page of its own; its See all opens the popular list.
    trending: '/discover/all/popular',
    rising: '/discover/all/rising',
    shared: '/discover/all/shared',
    updated: '/discover/all/updated',
    new: '/discover/all/new',
    completed: '/discover/all/completed',
    following: '/discover/all/following',
    picked: '/discover/all/picked',
    classics: '/discover/all/classics',
    // COOK-4e: the Cookbooks and guides shelf's See all page.
    cookbooks: '/discover/all/cookbooks',
    category: `/discover/c/${key}`,
    tag: `/discover/t/${key}`,
    writer: `/u/${key}/stories`,
    search: '/search/stories',
    library: `/library/${key}`,
    reader_library: `/u/${key}/library`,
    // GAPS-6: a reading list has its own page in the Library (ReadingListPage), not a See all page.
    reading_list: `/library/lists/${key}`,
    // S1-E5-17: a classic writer's works show only on the writer's own page (AuthorWorks), whose
    // address carries the name; the list's key is an ID, so this opens the classics.
    classic_author: '/classics',
  };
  // Step 2: the query string carries the search term, the filters and the sort.
  const query = listQuery(request);
  const search = query.toString();
  return search === '' ? paths[request.kind] : `${paths[request.kind]}?${search}`;
}

/**
 * The order a list has when the reader hasn't picked one: the same rule as the database's
 * list_default_sort() (S1-E5-03; S1-E5-02, first criterion). New stories are newest first,
 * Recently updated, the follows shelf and the library's shelves (S1-E4-03) by their last chapter;
 * "Most shared this week" by this week's shares (IDEAS-1e); every other list is popular.
 *
 * @param kind - which list
 * @returns the list's own sort
 */
export function listDefaultSort(kind: ListKind): SortOrder {
  if (kind === 'new') return 'newest';
  if (kind === 'updated' || kind === 'following' || kind === 'library') return 'updated';
  // GAPS-6: a reading list, like a library shelf, shows the story updated last first.
  if (kind === 'reading_list') return 'updated';
  if (kind === 'search') return 'relevance';
  if (kind === 'shared') return 'shared';
  return 'popular';
}

/**
 * A plain list with no filters, for a shelf.
 *
 * @param kind - which list
 * @param key - the category, tag or username, or null
 * @returns the request
 */
export function plainList(kind: ListKind, key: string | null = null): ListRequest {
  return { kind, key, categorySlug: null, completion: null, languageCode: null, sortOrder: null };
}

/**
 * The status filter from the address; anything else counts as no filter.
 *
 * @param value - ?status=
 * @returns ongoing, completed or null
 */
function completionFrom(value: string | null): CompletionStatus | null {
  return value === 'ongoing' || value === 'completed' ? value : null;
}

/**
 * The Rating filter from the address (user story 1.8); anything else counts as no filter.
 *
 * @param value - ?rating=
 * @returns a rating or null
 */
function ratingFrom(value: string | null): StoryRating | null {
  return storyRatings.find((rating) => rating === value) ?? null;
}

/**
 * The Length filter from the address (user story 1.8); anything else counts as no filter.
 *
 * @param value - ?length=
 * @returns short, long or null
 */
function lengthFrom(value: string | null): StoryLength | null {
  return storyLengths.find((length) => length === value) ?? null;
}

/**
 * "Leave out" from the address (user story 1.5): the known labels in ?without=, in the form's
 * order; unknown words are dropped.
 *
 * @param value - ?without=
 * @returns the labels to leave out, possibly none
 */
function leftOutLabelsFrom(value: string | null): StoryRatingReason[] {
  const asked = (value ?? '').split(',');
  return storyRatingReasons.filter((reason) => asked.includes(reason));
}

/**
 * "Ratings up to" and "Leave out" from the address, left out entirely when not set, so a list
 * without them keeps the same request (and the same cached page) as before (user story 1.5).
 *
 * @param search - the query string
 * @returns the choices that are set
 */
function readerChoicesFrom(
  search: URLSearchParams,
): Pick<ListRequest, 'highestRating' | 'leftOutLabels'> {
  const highestRating = ratingFrom(search.get('upto'));
  const leftOutLabels = leftOutLabelsFrom(search.get('without'));
  return {
    ...(highestRating === null ? {} : { highestRating }),
    ...(leftOutLabels.length === 0 ? {} : { leftOutLabels }),
  };
}

/**
 * The Genre filter from the address (S1-E3-01): a genre key; anything else counts as no filter.
 * A key that names no genre simply finds no story.
 *
 * @param value - ?genre=
 * @returns the genre slug or null
 */
function genreFrom(value: string | null): string | null {
  if (value !== null && /^[a-z_]{2,40}$/.test(value)) return value;
  return null;
}

/**
 * The Mood filter from the address (MOODS-2): a mood key, read like a genre key; a key that names
 * no mood simply finds no story.
 *
 * @param value - ?mood=
 * @returns the mood slug or null
 */
function moodFrom(value: string | null): string | null {
  return genreFrom(value);
}

/**
 * The sort from the address; anything else counts as the list's own order.
 *
 * @param value - ?sort=
 * @returns a known sort or null
 */
export function sortFrom(value: string | null): SortOrder | null {
  return sortChoicesFor('search').find((order) => order === value) ?? null;
}

/**
 * Reads the language filter from the address: one language code, or "any" for "Every language"
 * (MARKETS-2c); anything else is ignored, so the list follows the languages the reader reads.
 *
 * @param language - the "language" part of the address, or null
 * @returns the filter for the request
 */
function languageFrom(language: string | null): string | null {
  if (language === everyLanguage) return everyLanguage;
  if (language !== null && /^[a-z]{2}(-[A-Z]{2})?$/.test(language)) return language;
  return null;
}

/**
 * Reads "Popular in" from the address (MARKETS-2d): a two-letter country code or "everywhere";
 * anything else is ignored, so the page starts on the reader's own country.
 *
 * @param kind - which list
 * @param country - the "country" part of the address, or null
 * @returns the choice, or null
 */
function popularInFrom(kind: ListKind, country: string | null): string | null {
  if (kind !== 'popular' || country === null) return null;
  if (country === everywhereRanking || /^[A-Z]{2}$/.test(country)) return country;
  return null;
}

/**
 * The list behind an address.
 *
 * @param kind - which list the route stands for
 * @param key - the category, tag or username from the path, or null
 * @param search - the query string
 * @returns the request
 */
export function requestFromAddress(
  kind: ListKind,
  key: string | null,
  search: URLSearchParams,
): ListRequest {
  const language = search.get('language');
  const sortOrder = sortFrom(search.get('sort'));
  return {
    kind,
    key,
    // A category page is its own category filter.
    categorySlug: kind === 'category' ? null : search.get('category'),
    completion: completionFrom(search.get('status')),
    languageCode: languageFrom(language),
    // "Best match" belongs to search only (S1-E5-04).
    sortOrder: sortOrder === 'relevance' && kind !== 'search' ? null : sortOrder,
    // MARKETS-2d: only the popular list carries "Popular in".
    ...(kind === 'popular' ? { popularIn: popularInFrom(kind, search.get('country')) } : {}),
    // User story 1.8: the search's Rating and Length filters, and the Genre filter (S1-E3-01),
    // only when the address has them.
    ...rangeFiltersFrom(search),
    // User story 1.5: "Ratings up to" and "Leave out", only when the address has them.
    ...readerChoicesFrom(search),
  };
}

/**
 * The Rating, Length, Genre and Mood filters from the address, left out entirely when none is set, so
 * a list without them keeps the same request (and the same cached page) as before.
 *
 * @param search - the query string
 * @returns the filters that are set
 */
function rangeFiltersFrom(
  search: URLSearchParams,
): Pick<ListRequest, 'storyRating' | 'storyLength' | 'genreSlug' | 'moodSlug'> {
  const storyRating = ratingFrom(search.get('rating'));
  const storyLength = lengthFrom(search.get('length'));
  const genreSlug = genreFrom(search.get('genre'));
  const moodSlug = moodFrom(search.get('mood'));
  return {
    ...(storyRating === null ? {} : { storyRating }),
    ...(storyLength === null ? {} : { storyLength }),
    ...(genreSlug === null ? {} : { genreSlug }),
    ...(moodSlug === null ? {} : { moodSlug }),
  };
}

/** The route's address parts (React Router's useParams()). */
export interface ListRouteParams {
  listKind?: string;
  categorySlug?: string;
  tag?: string;
  /** The search term (?q=) on /search/stories (S1-E5-04). */
  searchTerm?: string;
  /** The shelf on /library/:shelf (S1-E4-03). */
  shelf?: string;
  /** The username on /u/:readerHandle/library (S1-E13-01). */
  readerHandle?: string;
  /** The genre on /discover/g/:genreSlug (SEO-FIX-6): the popular list of one genre. */
  genreSlug?: string;
  /** The mood on /discover/m/:moodSlug (MOODS-3): the popular list of one mood. */
  moodSlug?: string;
}

/**
 * Which list a route stands for, from the part of the address that is set.
 *
 * @param params - the route's parts: /discover/all/:listKind, /discover/c/:categorySlug,
 *   /discover/t/:tag, /library/:shelf, /u/:readerHandle/library or /search/stories (a writer's
 *   /u/:handle/stories is ProfileStoriesPage, board C05)
 * @returns the kind and its key, or null for an address such as /discover/all/nothing
 */
export function listFromParams(
  params: ListRouteParams,
): { kind: ListKind; key: string | null } | null {
  if (params.categorySlug !== undefined) return { kind: 'category', key: params.categorySlug };
  if (params.tag !== undefined) return { kind: 'tag', key: params.tag };
  // SEO-FIX-6: a genre page is the popular list with that genre's filter fixed by the path.
  if (params.genreSlug !== undefined) return { kind: 'popular', key: null };
  // MOODS-3: a mood page, the same way.
  if (params.moodSlug !== undefined) return { kind: 'popular', key: null };
  if (params.readerHandle !== undefined)
    return { kind: 'reader_library', key: params.readerHandle };
  if (params.searchTerm !== undefined) return { kind: 'search', key: params.searchTerm };
  // S1-E4-03: a library shelf; any other word is no list.
  if (params.shelf !== undefined) {
    const isShelf = ['reading', 'saved', 'finished'].includes(params.shelf);
    return isShelf ? { kind: 'library', key: params.shelf } : null;
  }
  const kind = discoverListKinds.find((known) => known === params.listKind);
  return kind === undefined ? null : { kind, key: null };
}

/**
 * The address of one genre's page (SEO-FIX-6; Robert, 14 Dec 2026: every genre, and any added
 * later, gets a page of its own for search engines). Genre slugs are plain a-z and "_", so they
 * need no encoding; encodeURIComponent() keeps that true for anything else.
 *
 * @param genreSlug - the genre (genres.slug)
 * @returns "/discover/g/<genre>"
 */
export function genrePageAddress(genreSlug: string): string {
  return `/discover/g/${encodeURIComponent(genreSlug)}`;
}

/**
 * The address of one mood's page (MOODS-3; Robert, 17 Dec 2026: people search by feeling, "sad
 * poems"). Mood slugs are plain a-z and "_", like genre slugs.
 *
 * @param moodSlug - the mood (moods.slug)
 * @returns "/discover/m/<mood>"
 */
export function moodPageAddress(moodSlug: string): string {
  return `/discover/m/${encodeURIComponent(moodSlug)}`;
}
