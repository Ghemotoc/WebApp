/**
 * dictionary-block: which word file holds a word (story S1-E4-18a).
 *
 * The English word list is cut into 256 files of many words each, so a file's name never tells
 * which word was pressed (Vera, 1 Jan 2027). Who uses it: the script that writes the files
 * (scripts/dictionary/) and the server function that reads them (server/word-meaning.ts); both
 * must agree, so the rule lives here once. It calls nothing.
 */

/** How many files the word list is cut into. */
export const dictionaryBlockCount = 256;

/** One meaning group as a file holds it: the word as written, its kind, up to three meanings. */
export type StoredEntry = [headword: string, kind: WordKind, meanings: string[]];

/** What a file says about one key (a word in small letters). */
export interface StoredWord {
  /** The word's own entries. */
  e?: StoredEntry[];
  /** Base words this is an irregular form of ("ran" of "run"), with the kind. */
  f?: [base: string, kind: WordKind][];
}

/** n noun, v verb, a adjective, r adverb (WordNet's own letters). */
export type WordKind = 'n' | 'v' | 'a' | 'r';

/** One file: key to word. */
export type DictionaryBlock = Record<string, StoredWord>;

/**
 * The file a key is in (FNV-1a, a short well-spread hash).
 *
 * @param key - the word in small letters
 * @returns the file's name without ending, "00" to "ff"
 */
export function dictionaryBlockName(key: string): string {
  let hash = 0x811c9dc5;
  for (const byte of new TextEncoder().encode(key)) {
    hash = Math.imul(hash ^ byte, 0x01000193) >>> 0;
  }
  return (hash % dictionaryBlockCount).toString(16).padStart(2, '0');
}
