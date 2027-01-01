/**
 * Reads the names for characters (S1-E3-28).
 *
 * Who calls it: hooks/useCharacterNames.ts. What it calls next: three database functions that
 * visitors may ask too: character_names_page(), character_names_list() and
 * random_character_names(). The database picks the random names and sorts each list by the
 * language's own alphabet. Nothing about the reader or the names they look at is kept.
 */
import type { NamesKind } from '@/lib/characterNames';
import type { AppSupabaseClient } from '@/lib/supabase';

/** A language with names, worded in the page's language. */
export interface NameLanguage {
  slug: string;
  /** The language's code, for how a screen reader says a name; null when none exists. */
  code: string | null;
  /** "Swedish"; missing for the names without a known language. */
  label?: string;
  /** "Swedish names". */
  names?: string;
  /** "Swedish first name". */
  first_one?: string;
  /** "Swedish first names". */
  first_many?: string;
  /** "Swedish last name". */
  last_one?: string;
  /** "Swedish last names". */
  last_many?: string;
}

/** A language in the list of languages. */
export interface ListedLanguage {
  slug: string;
  code: string | null;
  /** Null for "We're not sure". */
  label: string | null;
  /** The letters with a page each; empty for a language with one list. */
  letters: string[];
}

/** One name. */
export interface CharacterName {
  name: string;
  /** Null while nobody has found the meaning yet. */
  meaning: string | null;
  /** The language the meaning is written in: English where it has no translation yet. */
  meaning_language: string;
  /** The sources disagree about where the name comes from. */
  is_uncertain: boolean;
}

/** A name on a card, with the languages it is used in (two at most). */
export interface NameCardData extends CharacterName {
  languages: NameLanguage[];
}

/** One page of a list, up to 200 names. */
export interface NamesList {
  language: NameLanguage;
  letters: string[];
  letter: string;
  page: number;
  /** Every page of this letter, with the letters its first name starts with. */
  pages?: { page: number; starts_with: string }[];
  names?: CharacterName[];
  is_worth_listing: boolean;
  /** Whether any name on this page has a meaning. */
  has_meanings: boolean;
}

/** The main page, or the page of one language. */
export interface NamesPageData {
  language: NameLanguage | null;
  languages: ListedLanguage[];
  language_count: number;
  /** Whether the last names have pages; until then nothing leads to them. */
  has_last_names: boolean;
  /** Whether this language has a page in the other kind too; false on the main page. */
  has_other_kind: boolean;
  /** The name on the large card. */
  card: NameCardData;
  /** The ten names under it. */
  names: NameCardData[];
  /** The language's list; null on the main page. */
  list: NamesList | null;
  /** Whether any name of the language, or any at all on the main page, has a meaning. */
  has_meanings: boolean;
  /** Whether the origin of any of them is uncertain. */
  has_uncertain: boolean;
}

/** Which names to pick from. */
export interface RandomNamesChoice {
  kind: NamesKind;
  /** The page's language. */
  language: string;
  /** A language's address name, or null for any language. */
  languageSlug: string | null;
  /** A letter's address name, or null for any letter. */
  letter: string | null;
  howMany: number;
}

/**
 * Reads the main page or a language's page.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @param place - first or last names, and their language, or null for the main page
 * @returns the page, or null when there is none
 * @throws when the database can't be reached
 */
export async function fetchNamesPage(
  client: AppSupabaseClient,
  language: string,
  place: { kind: NamesKind; languageSlug: string | null },
): Promise<NamesPageData | null> {
  const { data, error } = await client.rpc('character_names_page', {
    wanted_kind: place.kind,
    wanted_language: language,
    // The generated types leave out that null means "every language".
    name_language: place.languageSlug as string,
  });
  if (error) throw new Error(error.message);
  return data as unknown as NamesPageData | null;
}

/**
 * Reads one page of a list.
 *
 * @param client - the shared Supabase client
 * @param language - the page's language
 * @param place - first or last names, their language, the letter (empty for one list) and the page
 * @returns the list, or null when there is none
 * @throws when the database can't be reached
 */
export async function fetchNamesList(
  client: AppSupabaseClient,
  language: string,
  place: { kind: NamesKind; languageSlug: string; letter: string; page: number },
): Promise<NamesList | null> {
  const { data, error } = await client.rpc('character_names_list', {
    wanted_kind: place.kind,
    wanted_language: language,
    name_language: place.languageSlug,
    name_letter: place.letter,
    page_number: place.page,
  });
  if (error) throw new Error(error.message);
  return data as unknown as NamesList | null;
}

/**
 * Picks random names.
 *
 * @param client - the shared Supabase client
 * @param choice - the kind, the language, the letter and how many (1 to 10)
 * @returns the names; fewer than asked when the list is that short
 * @throws when the database can't be reached
 */
export async function fetchRandomNames(
  client: AppSupabaseClient,
  choice: RandomNamesChoice,
): Promise<NameCardData[]> {
  const { data, error } = await client.rpc('random_character_names', {
    wanted_kind: choice.kind,
    wanted_language: choice.language,
    name_language: choice.languageSlug as string,
    name_letter: choice.letter as string,
    how_many: choice.howMany,
  });
  if (error) throw new Error(error.message);
  return (data as unknown as NameCardData[] | null) ?? [];
}

/** What a search by meaning found. */
export interface FoundNames {
  /** The best first: at most 200 by meaning, or ten by spelling. */
  names: NameCardData[];
  /** True when no name means the word, and these are only spelled almost like it. */
  is_spelling: boolean;
}

/**
 * Searches for names that mean a word (S1-E3-35). The word goes in the request's body, never in an
 * address, and nobody keeps or counts it (LEGAL and PRIVACY, 31 Dec 2026).
 *
 * @param client - the shared Supabase client
 * @param wish - first or last names, the page's language, the typed word and a language's address name, or null for any
 * @returns the names
 * @throws when the database can't be reached
 */
export async function fetchNamesByMeaning(
  client: AppSupabaseClient,
  wish: { kind: NamesKind; language: string; word: string; languageSlug: string | null },
): Promise<FoundNames> {
  const { data, error } = await client.rpc('search_character_names', {
    wanted_kind: wish.kind,
    wanted_language: wish.language,
    typed_words: wish.word,
    name_language: wish.languageSlug as string,
  });
  if (error) throw new Error(error.message);
  return data as unknown as FoundNames;
}
