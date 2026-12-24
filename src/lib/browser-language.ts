/**
 * The visitor's own language, read from what the browser asks for (LANG-3; Robert, 17 Dec 2026:
 * "browser language first visit, menu choice remembered").
 *
 * Why a file of its own (S1-E18-27): the server and the app must reach the same answer, or the page
 * arrives with its words in one language and is drawn in another. On 24 Dec 2026 a German browser
 * saw the English heading for more than a second before its own.
 * Who calls it: src/lib/language-preference.ts (the app's start), the language hooks in
 * src/features/language/ and server/start-data.ts (the page's first answers).
 * server/start-files.browser.js repeats the rule, because it runs before the app;
 * src/test/startFiles.test.ts keeps the two the same.
 * What it calls: the list of interface languages. Nothing here is stored.
 */
import { interfaceLanguages, type InterfaceLanguage } from '../schemas/interfaceLanguages';

/** Browser language codes that mean one of our languages under another name. */
const browserLanguageAliases: Record<string, string> = { no: 'nb', nn: 'nb' };

/**
 * The first language the browser prefers that the site offers.
 *
 * @param browserLanguages - the browser's languages, most preferred first ("ro-RO", "en-GB")
 * @param offeredLanguages - the languages the site offers this visitor
 * @returns the language; English, the site's main language, when nothing matches
 */
export function firstVisitLanguageOf(
  browserLanguages: readonly string[],
  offeredLanguages: readonly string[],
): InterfaceLanguage {
  for (const tag of browserLanguages) {
    // Step 1: "ro-RO" → "ro"; Norwegian "no" and "nn" read as Bokmål.
    const primary = tag.toLowerCase().split('-')[0] ?? '';
    const wanted = browserLanguageAliases[primary] ?? primary;
    // Step 2: the first one the site offers wins.
    const language = interfaceLanguages.find((known) => known === wanted);
    if (language !== undefined && offeredLanguages.includes(language)) return language;
  }
  // Step 3: nothing matched.
  return 'en';
}
