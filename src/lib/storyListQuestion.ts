/**
 * What a list of stories asks the database for: which list, in which languages, in which order and
 * which part of it (S1-E5-39, 26 Dec 2026).
 *
 * Why it is one file: a list's page asks the question twice, once on the server for the first HTML
 * and once in the browser. When the two differed, the first HTML's links and the screen showed
 * different stories under the same page number, and the server's answer was thrown away.
 * Who uses it: the screens (src/features/discovery/api/storyLists.ts, hooks/useStoryList.ts and
 * hooks/useStoryShelf.ts) and the server's first HTML (server/start-data.ts). It imports nothing,
 * so both sides can read it. What answers it: browse_stories() in the database.
 */

/** What a row asks for: one more story than it shows, so it knows there are more. */
export const shelfRows = 21;

/**
 * What a lower row on Read, Home or Classics asks for (S1-E20-05). Books that a higher row shows are left out
 * of it, so it needs more to choose from. The database answers 21 and 50 the quick way
 * (is_kept_story_row()); any other number goes through the whole library.
 */
export const longShelfRows = 50;

/** The part of a list this file needs to know. */
export interface AskedList {
  /** The list's kind, as browse_stories() names it ("classics", "category"). */
  kind: string;
  /** The category, tag, username or search term; null for a list without one. */
  key: string | null;
  /** The language picked in the filter, everyLanguage, or null for none picked. */
  languageCode: string | null;
  /** The sort the reader picked, or null for the list's own order. */
  sortOrder: string | null;
}

/** What the lists need to know about a reader's languages. */
export interface ReaderLanguages {
  /** The languages the reader reads (useReadingLanguageFilter). */
  languages: readonly string[];
  /** True when the reader picked none, so the list above is only the default. */
  isDefault: boolean;
  /** The language the page is shown in. */
  interfaceLanguage: string;
}

/** The language filter's value for "Every language" (MARKETS-2c). */
export const everyLanguage = 'any';

/**
 * The lists that follow the languages someone reads (MARKETS-2c): Discover's shelves, the category
 * and tag pages, Trending and "Picked for you". A writer's own stories, the library, search and
 * Following show every language; the classics too, with the reader's languages first
 * (languagesFirstFor, CLASSICS-ORDER).
 */
const readingLanguageKinds: ReadonlySet<string> = new Set([
  'updated',
  'new',
  'completed',
  'category',
  'tag',
  'popular',
  'trending',
  'rising',
  'picked',
  'shared',
  'cookbooks',
]);

/**
 * Says whether a list follows the languages someone reads.
 *
 * @param kind - the list's kind
 * @returns true for Discover's lists, Trending and the genre pages
 */
export function followsReadingLanguages(kind: string): boolean {
  return readingLanguageKinds.has(kind);
}

/**
 * The language filter browse_stories() gets: one code, several separated by commas, or none.
 *
 * @param list - the list
 * @param readingLanguages - the languages the reader reads
 * @returns the filter, or null for every language
 */
export function languageFilterFor(
  list: AskedList,
  readingLanguages: readonly string[],
): string | null {
  // Step 1: a language picked in the filter wins; "Every language" turns the filter off.
  if (list.languageCode === everyLanguage) return null;
  if (list.languageCode !== null) return list.languageCode;
  // Step 2: otherwise the lists that follow them show the languages the reader reads.
  if (!followsReadingLanguages(list.kind) || readingLanguages.length === 0) return null;
  return readingLanguages.join(',');
}

/**
 * The languages whose stories come first on a list (CLASSICS-ORDER; Robert's decision card
 * "Reader's languages first", 27 Nov 2026, 20:33 UTC): on the classics list only, the reader's
 * languages (Settings › Reading languages), or the page's language when none are picked. Every
 * other language follows, so nothing is hidden. A language picked in the filter, or a sort the
 * reader picked, leaves the list's order alone: "Popular" picked is by popularity only.
 *
 * @param list - the list; its sort is null until the reader picks one
 * @param reader - the reader's languages and the page's language
 * @returns the codes separated by commas, or null for the list's own order
 */
export function languagesFirstFor(list: AskedList, reader: ReaderLanguages): string | null {
  // Step 1: only the classics list, in its own order, with no one language picked.
  if (list.kind !== 'classics' || list.sortOrder !== null) return null;
  if (list.languageCode !== null && list.languageCode !== everyLanguage) return null;
  // Step 2: the reader's own pick, or the page's language when they picked none.
  if (reader.isDefault || reader.languages.length === 0) return reader.interfaceLanguage;
  return reader.languages.join(',');
}

/** The arguments of browse_stories() that every list sends. */
export interface StoryListQuestion {
  list_kind: string;
  list_key?: string;
  language?: string;
  languages_first?: string;
  sort_order?: string;
  page_size: number;
  page_offset: number;
}

/**
 * The question one part of a list asks browse_stories(), without the reader's other filters.
 *
 * @param list - the list; a sort nobody picked is left out, and the database then uses the list's
 *   own order (list_default_sort())
 * @param reader - the reader's languages
 * @param part - how many stories, and how many come before them
 * @returns the function's arguments, with only those that are set
 */
export function storyListQuestion(
  list: AskedList,
  reader: ReaderLanguages,
  part: { pageSize: number; offset: number },
): StoryListQuestion {
  const language = languageFilterFor(list, reader.languages);
  const languagesFirst = languagesFirstFor(list, reader);
  return {
    list_kind: list.kind,
    ...(list.key === null ? {} : { list_key: list.key }),
    ...(language === null ? {} : { language }),
    ...(languagesFirst === null ? {} : { languages_first: languagesFirst }),
    ...(list.sortOrder === null ? {} : { sort_order: list.sortOrder }),
    page_size: part.pageSize,
    page_offset: part.offset,
  };
}
