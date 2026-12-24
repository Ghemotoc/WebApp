/**
 * Which two languages the landing page editor shows side by side, and how many texts a language
 * still misses (story S1-E18-21).
 *
 * English is always one of them, because every other language is written from it and compared with
 * it. The other is Romanian until staff pick another.
 * Why a context: the pair is chosen once, above the page, and read by five groups of fields below
 * it (blocks, questions, cards, the preview and the search fields).
 * Who calls it: LandingEditorForm gives the pair; the field groups read it. What it calls: nothing.
 */
import { createContext, useContext } from 'react';

import type { LandingContent, LandingLanguage } from '@/schemas/landingPages';

import { blockWordsIn } from './blockLanguages';

/** The language picked by staff, then English. */
export type EditedLanguages = readonly [LandingLanguage, 'en'];

/** The pair for the fields below; Romanian and English when nothing gives another. */
export const EditedLanguagesContext = createContext<EditedLanguages>(['ro', 'en']);

/**
 * The two languages to show.
 *
 * @returns the pair, English last
 */
export function useEditedLanguages(): EditedLanguages {
  return useContext(EditedLanguagesContext);
}

/** Whether a stored value is a text with something in it. */
function isWritten(value: unknown): boolean {
  return typeof value === 'string' && value.trim() !== '';
}

/**
 * How many items of a list (questions, cards, steps) have a part in English and not in a language.
 *
 * @returns the number of items to finish
 */
function missingItems(english: readonly object[], own: unknown): number {
  const ownItems = Array.isArray(own) ? (own as Array<Record<string, unknown> | undefined>) : [];
  return english.filter((item, position) =>
    Object.entries(item).some(
      ([part, words]) => isWritten(words) && !isWritten(ownItems[position]?.[part]),
    ),
  ).length;
}

/**
 * How many texts the English page has and a language doesn't: the same count as the database's
 * landing_missing_words(), which decides what visitors read. The search fields don't count,
 * because an empty one uses the page's own title.
 *
 * @param content - the page as the editor holds it
 * @param language - the language to count for
 * @returns the number; an unfinished question, card or step counts once
 */
export function countMissingTexts(content: LandingContent, language: LandingLanguage): number {
  let missing = 0;
  for (const block of content.blocks) {
    const own = blockWordsIn(block, language);
    for (const [field, english] of Object.entries(block.en)) {
      if (Array.isArray(english)) missing += missingItems(english, own[field]);
      else if (isWritten(english) && !isWritten(own[field])) missing += 1;
    }
  }
  return missing;
}
