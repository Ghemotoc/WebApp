/**
 * The texts of the languages besides English and Romanian, for code that runs in the browser and on
 * the server alike and so can't ask i18next: the search titles of the list pages, Search and a series
 * (story S1-E18-02).
 *
 * Why a place to remember them in: nine languages imported by name would send every reader words
 * they never read. So this file starts empty. In the browser a language's own built file fills it, and
 * only somebody who reads in that language downloads that file (src/lib/other-languages/). On the
 * server server/page-texts.ts fills it with the few files the first HTML needs.
 * Who calls it: listFormWords.ts, searchTitleWords.ts and pageHeadWords.ts beside it, the head files
 * in server/, and the two that fill it. What it calls: withEnglishBehind.ts.
 */
import { withEnglishBehind } from './withEnglishBehind';

/** One language's text files, or the parts of them that are needed, by namespace ("searchPages"). */
export type LanguageTexts = Record<string, object>;

/** What is known so far, by language code. */
const knownTexts = new Map<string, LanguageTexts>();

/**
 * Remembers a language's texts.
 *
 * @param language - the language code ("sv")
 * @param texts - its texts by namespace; they replace what was known for the language
 */
export function rememberLanguageTexts(language: string, texts: LanguageTexts): void {
  knownTexts.set(language, texts);
}

/**
 * A namespace's texts exactly as they were remembered.
 *
 * @param language - the page's language ("sv", "ro")
 * @param namespace - the text file's name ("authorNames")
 * @returns the texts, or undefined when the language's file isn't here (always so for English)
 */
export function rememberedTexts(language: string, namespace: string): object | undefined {
  return knownTexts.get(language)?.[namespace];
}

/**
 * One namespace's texts in a language.
 *
 * @param language - the page's language ("sv", "ro-RO")
 * @param namespace - the text file's name ("searchPages")
 * @param written - the English and the Romanian texts, which the caller imports itself
 * @returns the Romanian texts for Romanian or a remembered language's, with English for a text it
 *   doesn't have yet; English for every other
 */
export function textsInLanguage<EnglishTexts extends object>(
  language: string,
  namespace: string,
  written: { en: EnglishTexts; ro: object },
): EnglishTexts {
  // Step 1: "ro-RO" reads as "ro".
  const code = language.toLowerCase().split('-')[0] ?? language;
  // A Romanian text that still waits for its translation reads in English (S1-E19-04).
  if (code === 'ro') return withEnglishBehind(written.ro, written.en);
  // Step 2: a language whose texts are here, laid over the English ones.
  const own = knownTexts.get(code)?.[namespace];
  return own === undefined ? written.en : withEnglishBehind(own, written.en);
}
