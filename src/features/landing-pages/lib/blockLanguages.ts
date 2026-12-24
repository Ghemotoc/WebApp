/**
 * The languages inside one block of a landing page: reading one that may not be there yet, and
 * changing a list in every language at once (story S1-E18-21).
 *
 * Why a list changes in every language at once: the page shows the same questions, cards and steps
 * in each language, and the database compares each list with the English one.
 * Who calls it: blocks.ts, entries.ts, brandWords.ts, LandingQuestions and the staff editor.
 * What it calls: nothing; every helper returns new objects, so React sees the change.
 */
import { interfaceLanguages } from '@/schemas/interfaceLanguages';
import type { LandingBlock, LandingBlockWords, LandingLanguage } from '@/schemas/landingPages';

/**
 * A block's words in one language.
 *
 * @returns the words, or an empty group when the block has none in that language yet
 */
export function blockWordsIn(block: LandingBlock, language: LandingLanguage): LandingBlockWords {
  return block[language] ?? {};
}

/**
 * Changes the words of every language a block has.
 *
 * @param block - the block
 * @param change - makes the new words of one language
 * @returns the new block; a language it doesn't have stays out of it
 */
export function withEveryLanguage(
  block: LandingBlock,
  change: (words: LandingBlockWords, language: LandingLanguage) => LandingBlockWords,
): LandingBlock {
  const changed = { ...block };
  for (const language of interfaceLanguages) {
    const words = block[language];
    if (words !== undefined) changed[language] = change(words, language);
  }
  return changed;
}

/**
 * A list as long as the English one, so the third question of a language stays the third one even
 * while its first two are still to be written.
 *
 * @param items - the language's own list
 * @param englishCount - how many the English list has
 * @param empty - an item without words
 * @returns the list, with empty items at the end where it was shorter
 */
export function asLongAsEnglish<Item extends object>(
  items: readonly Item[],
  englishCount: number,
  empty: Item,
): Item[] {
  const missing = Math.max(0, englishCount - items.length);
  return [...items, ...Array.from({ length: missing }, () => ({ ...empty }))];
}
