/**
 * Editing the entries of a Cards or Steps block: add, remove and change one card or step, always
 * in every language at once (story S1-E11-34; bundle CMS-2b; more than two languages, S1-E18-21).
 *
 * Why every language at once: the page shows the same list in each language, and the database
 * refuses lists of different lengths (landing_block_extra_problems(), "entries:wrong_number").
 * Who calls it: EntryItemsFields (the editor) and newBlock() in blocks.ts. What it calls:
 * blockLanguages.ts; every helper returns a new block, so React sees the change.
 */
import {
  landingEntryCounts,
  type LandingBlock,
  type LandingEntry,
  type LandingEntryKind,
  type LandingLanguage,
} from '@/schemas/landingPages';

import { asLongAsEnglish, blockWordsIn, withEveryLanguage } from './blockLanguages';

/** A card or step nobody has written yet. */
const emptyEntry: LandingEntry = { title: '', body: '' };

/**
 * Says whether a block is made of entries, and narrows its kind.
 *
 * @param kind - the block's kind
 * @returns true for Cards and Steps
 */
export function isEntryKind(kind: string): kind is LandingEntryKind {
  return kind in landingEntryCounts;
}

/**
 * The entries of a block in one language.
 *
 * @returns the list (empty when the block has none)
 */
export function entriesOf(block: LandingBlock, language: LandingLanguage): LandingEntry[] {
  return blockWordsIn(block, language).entries ?? [];
}

/**
 * A language's entries, with an empty one wherever only the English list goes on.
 *
 * @returns the list the editor changes
 */
function everyEntryOf(block: LandingBlock, language: LandingLanguage): LandingEntry[] {
  return asLongAsEnglish(entriesOf(block, language), entriesOf(block, 'en').length, emptyEntry);
}

/**
 * The fewest entries a new Cards or Steps block starts with, all empty.
 *
 * @param kind - cards or steps
 * @returns the empty entries
 */
export function emptyEntries(kind: LandingEntryKind): LandingEntry[] {
  return Array.from({ length: landingEntryCounts[kind].fewest }, () => ({ ...emptyEntry }));
}

/**
 * Adds an empty entry at the end of every language.
 *
 * @returns the new block
 */
export function addEntry(block: LandingBlock): LandingBlock {
  return withEveryLanguage(block, (words, language) => ({
    ...words,
    entries: [...everyEntryOf(block, language), { ...emptyEntry }],
  }));
}

/**
 * Removes one entry from every language.
 *
 * @returns the new block
 */
export function removeEntry(block: LandingBlock, index: number): LandingBlock {
  return withEveryLanguage(block, (words, language) => ({
    ...words,
    entries: everyEntryOf(block, language).filter((_, position) => position !== index),
  }));
}

/** Which part of which entry, in which language. */
export interface EntryPlace {
  language: LandingLanguage;
  index: number;
  part: keyof LandingEntry;
}

/**
 * Changes the title or the words of one entry in one language.
 *
 * @param block - the Cards or Steps block
 * @param place - the language, the entry's place and "title" or "body"
 * @param value - the new words
 * @returns the new block
 */
export function withEntryPart(block: LandingBlock, place: EntryPlace, value: string): LandingBlock {
  const entries = everyEntryOf(block, place.language).map((entry, position) =>
    position === place.index ? { ...entry, [place.part]: value } : entry,
  );
  return { ...block, [place.language]: { ...blockWordsIn(block, place.language), entries } };
}
