/**
 * searchUnderstanding: plain words in a search read as filters (SEARCH-2c, board A08b).
 *
 * "finished fantasy in french about dragons" comes back from the database (understand_search())
 * as parts: Completed, Fantasy and French are filters, "in" and "about" are joining words and
 * "dragons" is what is left to search for. This file decides what the page does with them:
 * - a filter is APPLIED: it shows as a chip and narrows the stories;
 * - unless the reader took its chip off (?plain= lists those kinds): its words go back into the
 *   search, as typed;
 * - or the address already sets that filter (?status=, ?language=, ?genre=, ?category=, ?length=,
 *   ?rating=), because the reader picked it: the address wins, and the word is dropped;
 * - "Search for … instead" (?exact=1) reads nothing: the words stay exactly as typed.
 * The address keeps the words as typed, so a shared link reads the same way.
 * Kept apart from the components so a component file exports only components.
 * Who uses it: SearchResults (useShownSearch) and SearchUnderstoodChips.
 * What it calls: storiesRequest() and paramsFor() for the address rules the page already has.
 */
import {
  everywhereRanking,
  type CompletionStatus,
  type ListRequest,
  type StoryLength,
} from '@/features/discovery/api/storyLists';
import { everyLanguage } from '@/lib/storyListQuestion';
import type { StoryRating } from '@/schemas/story';

import { exactParam, paramsFor, type SearchTab } from './searchFilters';

/** The kinds of filter a search in plain words can name. */
export const understoodKinds = [
  'genre',
  'category',
  'language',
  'completion',
  'length',
  'rating',
] as const;

/** One kind of filter read from the words. */
export type UnderstoodKind = (typeof understoodKinds)[number];

/** One part of a search, as understand_search() returns it. */
export interface SearchPart {
  /** 'words' to search for, 'filler' for a joining word, or the filter it names. */
  kind: 'words' | 'filler' | UnderstoodKind;
  /** The words as typed. */
  text: string;
  /** The genre or category slug, language code, status, length or rating; null for words and
   * joining words. */
  value: string | null;
}

/** What understand_search() read in a search: its parts, in the order typed. */
export interface SearchUnderstanding {
  parts: SearchPart[];
}

/** One filter the page applies, with the words that named it. */
export interface UnderstoodFilter {
  kind: UnderstoodKind;
  value: string;
  text: string;
}

/** What the page searches for once the words are read. */
export interface AppliedSearch {
  /** The words still searched for; empty when every word was a filter or a joining word. */
  words: string;
  /** The filters applied, one chip each, in the order typed. */
  filters: UnderstoodFilter[];
  /** The parts, to rebuild the search with corrected words ("Did you mean …?"). */
  parts: SearchPart[];
  /** Which parts went into the words, by position in parts. */
  wordParts: number[];
}

/** The address flag that lists the filter kinds the reader took off as chips (?plain=genre,…). */
export const plainParam = 'plain';

/** The address parameter that sets each kind of filter from the filter column. */
const addressParamFor: Record<UnderstoodKind, string> = {
  genre: 'genre',
  category: 'category',
  language: 'language',
  completion: 'status',
  length: 'length',
  rating: 'rating',
};

/** The story list field each kind of filter sets. */
const fieldFor = {
  genre: 'genreSlug',
  category: 'categorySlug',
  language: 'languageCode',
  completion: 'completion',
  length: 'storyLength',
  rating: 'storyRating',
} as const satisfies Record<UnderstoodKind, keyof ListRequest>;

/**
 * Whether a kind is one of the filter kinds (not words or a joining word).
 *
 * @param kind - a part's kind
 * @returns true for genre, category, language, completion, length and rating
 */
function isUnderstoodKind(kind: string): kind is UnderstoodKind {
  return understoodKinds.some((each) => each === kind);
}

/**
 * The filter kinds the reader took off as chips, from the address.
 *
 * @param params - the address's query string
 * @returns the kinds listed in ?plain=
 */
export function plainKindsFrom(params: URLSearchParams): Set<UnderstoodKind> {
  const listed = (params.get(plainParam) ?? '').split(',');
  return new Set(listed.filter(isUnderstoodKind));
}

/** What happens to one part of the search. */
type PartUse = 'filter' | 'words' | 'dropped';

/**
 * What one part does: a filter, words to search for, or nothing.
 *
 * @param part - the part
 * @param params - the address's query string
 * @param plainKinds - the kinds the reader took off
 * @returns its use; joining words are decided afterwards
 */
function useOf(part: SearchPart, params: URLSearchParams, plainKinds: Set<UnderstoodKind>) {
  // Step 1: plain words, and joining words until we know whether any filter applies.
  if (!isUnderstoodKind(part.kind) || part.value === null) return 'words';
  // Step 2: a chip the reader took off: its words are searched for again, as typed.
  if (plainKinds.has(part.kind)) return 'words';
  // Step 3: the filter column already sets this filter: the reader's choice wins, the word goes.
  if (params.has(addressParamFor[part.kind])) return 'dropped';
  return 'filter';
}

/**
 * Applies what the database read in a search to this address.
 *
 * @param understanding - the parts, or null when nothing was read (or while loading)
 * @param params - the address's query string
 * @returns the words and the filters, or null to search for the words exactly as typed
 */
export function applyUnderstanding(
  understanding: SearchUnderstanding | null,
  params: URLSearchParams,
): AppliedSearch | null {
  // Step 1: nothing read, or "Search for … instead": the words as typed.
  if (understanding === null || params.get(exactParam) === '1') return null;
  const plainKinds = plainKindsFrom(params);
  const uses: PartUse[] = understanding.parts.map((part) => useOf(part, params, plainKinds));
  // Step 2: no filter applies and no word was dropped: the words as typed, joining words included.
  if (!uses.some((use) => use !== 'words')) return null;
  // Step 3: once a filter is read, joining words ("in", "about") are no longer searched for.
  const filters: UnderstoodFilter[] = [];
  const wordParts: number[] = [];
  understanding.parts.forEach((part, index) => {
    const use = uses[index];
    if (use === 'filter' && isUnderstoodKind(part.kind) && part.value !== null) {
      filters.push({ kind: part.kind, value: part.value, text: part.text });
    } else if (use === 'words' && part.kind !== 'filler') {
      wordParts.push(index);
    }
  });
  const words = wordParts.map((index) => understanding.parts[index]?.text ?? '').join(' ');
  return { words, filters, parts: understanding.parts, wordParts };
}

/**
 * The stories list for the applied search: the filters set, and, when no word is left to search
 * for, the most read stories that match them (a search needs words; "fantasy in french" is a
 * list of French fantasy stories).
 *
 * @param base - the list for the words left, with the address's filters (storiesRequest())
 * @param applied - the applied search
 * @returns the list to read
 */
export function requestWithUnderstanding(base: ListRequest, applied: AppliedSearch): ListRequest {
  // Step 1: each applied filter sets its field.
  const request: ListRequest = { ...base };
  for (const filter of applied.filters) setFilterField(request, filter);
  if (applied.words.trim() !== '') return request;
  // Step 2: no words left: the most read stories with these filters, in every language unless
  // one is named, ranked everywhere (not by the reader's country).
  const sortOrder =
    request.sortOrder === null || request.sortOrder === 'relevance' ? 'popular' : request.sortOrder;
  return {
    ...request,
    kind: 'popular',
    key: null,
    sortOrder,
    popularIn: everywhereRanking,
    languageCode: request.languageCode ?? everyLanguage,
  };
}

/**
 * Sets the story list field one applied filter names. The database only sends values from its
 * own lists (understand_search()), so each value is one the list accepts.
 *
 * @param request - the list to change
 * @param filter - the applied filter
 */
function setFilterField(request: ListRequest, filter: UnderstoodFilter): void {
  if (filter.kind === 'completion') request.completion = filter.value as CompletionStatus;
  if (filter.kind === 'rating') request.storyRating = filter.value as StoryRating;
  if (filter.kind === 'length') request.storyLength = filter.value as StoryLength;
  if (filter.kind === 'genre') request.genreSlug = filter.value;
  if (filter.kind === 'category') request.categorySlug = filter.value;
  if (filter.kind === 'language') request.languageCode = filter.value;
}

/**
 * The search as typed with its words swapped for corrected ones, for "Did you mean …?": the
 * filters' words stay where they were.
 *
 * @param applied - the applied search
 * @param suggestion - the corrected words (for applied.words)
 * @returns the whole search to put in the address
 */
export function termWithCorrectedWords(applied: AppliedSearch, suggestion: string): string {
  const corrected = suggestion.trim().split(/\s+/);
  const slots = applied.wordParts.map(
    (index) => (applied.parts[index]?.text ?? '').split(/\s+/).length,
  );
  const slotTotal = slots.reduce((total, count) => total + count, 0);
  // Step 1: a different number of words: the filters' words, then the suggestion.
  if (slotTotal !== corrected.length) {
    return [...applied.filters.map((filter) => filter.text), suggestion].join(' ');
  }
  // Step 2: the same number: each searched part takes its corrected words, in place.
  let next = 0;
  return applied.parts
    .map((part, index) => {
      const slot = applied.wordParts.indexOf(index);
      if (slot === -1) return part.text;
      const count = slots[slot] ?? 0;
      const words = corrected.slice(next, next + count).join(' ');
      next += count;
      return words;
    })
    .join(' ');
}

/**
 * The query string with one chip taken off: its words are searched for again.
 *
 * @param params - the address's query string now
 * @param kind - the kind of filter taken off
 * @returns the new query string
 */
export function paramsWithoutFilter(
  params: URLSearchParams,
  kind: UnderstoodKind,
): URLSearchParams {
  const next = new URLSearchParams(params);
  const plainKinds = plainKindsFrom(params);
  plainKinds.add(kind);
  next.set(plainParam, [...plainKinds].join(','));
  return next;
}

/** The fields a reader changes in the filter column. */
const changeableFields = [
  'completion',
  'languageCode',
  'genreSlug',
  'storyRating',
  'storyLength',
  'sortOrder',
] as const;

/** What a change in the filter column needs to become an address. */
export interface FilterChange {
  /** The list as the reader left it. */
  next: ListRequest;
  /** The list the page showed (with the applied filters). */
  shown: ListRequest;
  /** The list the address alone asks for (without the applied filters). */
  base: ListRequest;
  /** The applied search, or null. */
  applied: AppliedSearch | null;
  /** The words as typed. */
  term: string;
  tab: SearchTab;
  isExact: boolean;
  /** The address's query string now. */
  params: URLSearchParams;
}

/**
 * The query string for a change in the filter column. Only what the reader changed goes in the
 * address, so the applied filters stay chips; an applied filter the reader clears is taken off as
 * its chip would be.
 *
 * @param change - the lists, the applied search and the address now
 * @returns the new query string
 */
export function paramsForChange(change: FilterChange): URLSearchParams {
  const { next, shown, base } = change;
  // Step 1: a field the reader left as shown keeps what the address had.
  const kept: ListRequest = { ...next, kind: 'search', key: change.term };
  for (const field of changeableFields) {
    if (next[field] === shown[field]) Object.assign(kept, { [field]: base[field] ?? null });
  }
  const params = paramsFor(kept, change.tab, change.isExact);
  // Step 2: the chips the reader took off stay off, and a cleared applied filter joins them.
  const plainKinds = plainKindsAfter(change);
  if (plainKinds.size > 0) params.set(plainParam, [...plainKinds].join(','));
  return params;
}

/**
 * The kinds taken off after a change: those already off, plus every applied filter the reader
 * cleared in the filter column (picking "Both" or "Any" for it).
 *
 * @param change - the lists, the applied search and the address now
 * @returns the kinds for ?plain=
 */
function plainKindsAfter(change: FilterChange): Set<UnderstoodKind> {
  const { next, shown, applied } = change;
  const plainKinds = plainKindsFrom(change.params);
  for (const filter of applied?.filters ?? []) {
    const field = fieldFor[filter.kind];
    const isCleared = next[field] === null || next[field] === undefined;
    if (next[field] !== shown[field] && isCleared) plainKinds.add(filter.kind);
  }
  return plainKinds;
}
