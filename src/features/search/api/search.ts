/**
 * Search: the writers and tags a search finds (story S1-E5-04), and the tags trending this week
 * on the Search page (user story 1.7, board A07). Stories are an ordinary story
 * list (browse_stories() with the list 'search'), so they come through
 * src/features/discovery/api/storyLists.ts.
 *
 * Who calls it: hooks/useSearchResults.ts.
 * What it calls next: search_writers() and search_tags() (…_s1_e5_04_search.sql; close spellings
 * since SEARCH-2a), search_suggestion() (…_search_2a_typo_fixes.sql), and
 * trending_tags() (…_books_a07_trending_tags.sql). All of them leave out
 * what this reader may not see: writers with no story the reader may see (so readers' own
 * accounts are never listed), both sides of a block, and anything a moderator hid. Neither
 * answers a user ID.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { SearchPart, SearchUnderstanding } from '../lib/searchUnderstanding';

/** A writer a search found. */
export interface FoundWriter {
  handle: string;
  displayName: string;
  bio: string;
  /** How many of their stories the reader may see. */
  storyCount: number;
}

/** A tag a search found. */
export interface FoundTag {
  /** The stored name; screens show it in the interface language (useTagCatalogue). */
  name: string;
  storyCount: number;
}

/** One page of a group, with how many the group holds. */
export interface FoundPage<Item> {
  total: number;
  items: Item[];
}

/** Which page to read. */
export interface PageWindow {
  pageSize: number;
  offset: number;
}

/**
 * Reads a JSON answer's list as plain objects.
 *
 * @param value - the list as the database sent it
 * @returns the entries that are objects
 */
function entriesOf(value: unknown): Record<string, unknown>[] {
  if (!Array.isArray(value)) return [];
  return value.filter(
    (entry): entry is Record<string, unknown> => typeof entry === 'object' && entry !== null,
  );
}

/**
 * Reads a JSON value as text, empty when it isn't text.
 *
 * @param value - the value
 * @returns the text
 */
function textOf(value: unknown): string {
  return typeof value === 'string' ? value : '';
}

/**
 * The writers whose username or pen name answers a search.
 *
 * @param client - the shared Supabase client
 * @param term - what the reader typed
 * @param window - the page
 * @returns the page and the total
 * Errors: throws when the database can't be reached.
 */
export async function fetchFoundWriters(
  client: AppSupabaseClient,
  term: string,
  window: PageWindow,
): Promise<FoundPage<FoundWriter>> {
  const { data, error } = await client.rpc('search_writers', {
    term,
    page_size: window.pageSize,
    page_offset: window.offset,
  });
  if (error !== null) throw new Error(`Could not search the writers: ${error.message}`);
  const answer = (data ?? {}) as { total?: unknown; writers?: unknown };
  return {
    total: typeof answer.total === 'number' ? answer.total : 0,
    items: entriesOf(answer.writers).map((writer) => ({
      handle: textOf(writer.handle),
      displayName: textOf(writer.display_name),
      bio: textOf(writer.bio),
      storyCount: typeof writer.story_count === 'number' ? writer.story_count : 0,
    })),
  };
}

/**
 * The approved tags whose name, in any language, answers a search.
 *
 * @param client - the shared Supabase client
 * @param term - what the reader typed
 * @param window - the page
 * @returns the page and the total
 * Errors: throws when the database can't be reached.
 */
export async function fetchFoundTags(
  client: AppSupabaseClient,
  term: string,
  window: PageWindow,
): Promise<FoundPage<FoundTag>> {
  const { data, error } = await client.rpc('search_tags', {
    term,
    page_size: window.pageSize,
    page_offset: window.offset,
  });
  if (error !== null) throw new Error(`Could not search the tags: ${error.message}`);
  const answer = (data ?? {}) as { total?: unknown; tags?: unknown };
  return {
    total: typeof answer.total === 'number' ? answer.total : 0,
    items: entriesOf(answer.tags).map((tag) => ({
      name: textOf(tag.name),
      storyCount: typeof tag.story_count === 'number' ? tag.story_count : 0,
    })),
  };
}

/**
 * The tags most read this week, over the stories the reader may see (user story 1.7, board A07).
 *
 * @param client - the shared Supabase client
 * @param howMany - how many tags (board A07 draws eight)
 * @returns the tag names, the most read first; empty in a week with no reads
 * Errors: throws when the database can't be reached.
 */
export async function fetchTrendingTags(
  client: AppSupabaseClient,
  howMany: number,
): Promise<string[]> {
  const { data, error } = await client.rpc('trending_tags', { how_many: howMany });
  if (error !== null) throw new Error(`Could not read the trending tags: ${error.message}`);
  return Array.isArray(data) ? data.filter((name): name is string => typeof name === 'string') : [];
}

/**
 * The same search with each misspelt word swapped for the closest word the listed stories use,
 * for "Did you mean …?" and "Showing results for …" (SEARCH-2a, boards A08b and A08c).
 *
 * @param client - the shared Supabase client
 * @param term - what the reader typed
 * @returns the corrected search, or null when nothing needs correcting or the corrected search
 *   would find no story this reader may see (the database checks that, so a suggestion never
 *   points at a story above the reader's age, a blocked writer or a hidden story)
 * Errors: throws when the database can't be reached.
 */
export async function fetchSearchSuggestion(
  client: AppSupabaseClient,
  term: string,
): Promise<string | null> {
  const { data, error } = await client.rpc('search_suggestion', { term });
  if (error !== null) throw new Error(`Could not read the search suggestion: ${error.message}`);
  return typeof data === 'string' && data.trim() !== '' ? data : null;
}

/**
 * What the database reads in a search in plain words: the filters it names and the words left
 * (SEARCH-2c, board A08b).
 *
 * @param client - the shared Supabase client
 * @param term - what the reader typed
 * @returns the parts in the order typed, or null when no filter is named, the search is a story's
 *   title, or it is too long to read
 * Errors: throws when the database can't be reached.
 */
export async function fetchSearchUnderstanding(
  client: AppSupabaseClient,
  term: string,
): Promise<SearchUnderstanding | null> {
  const { data, error } = await client.rpc('understand_search', { term });
  if (error !== null) throw new Error(`Could not read the search: ${error.message}`);
  return understandingFrom(data);
}

/** The part kinds the database may send back. */
const partKinds: readonly SearchPart['kind'][] = [
  'words',
  'filler',
  'genre',
  'language',
  'completion',
  'rating',
];

/**
 * Checks the database's answer, keeping only parts of a known shape.
 *
 * @param data - understand_search()'s answer
 * @returns the understanding, or null when there is none
 */
function understandingFrom(data: unknown): SearchUnderstanding | null {
  if (data === null || typeof data !== 'object' || !('parts' in data)) return null;
  const parts: SearchPart[] = [];
  for (const part of entriesOf(data.parts)) {
    const kind = partKinds.find((each) => each === part.kind);
    if (kind === undefined) continue;
    const value = typeof part.value === 'string' ? part.value : null;
    parts.push({ kind, text: textOf(part.text), value });
  }
  return parts.length === 0 ? null : { parts };
}
