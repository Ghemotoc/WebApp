/**
 * The author of a classic, in the page's language (story S1-E18-29).
 *
 * Why: about 1,600 classics have no known author, so the database holds a description in English in
 * the author's place: "Hindu scripture", "Traditional (Swedish)", "Unknown lyricist". A description
 * is not a name, so it is translated; a real author's name never is (Robert, 24 Dec 2026, 18:07
 * UTC: "Hindu scripture" is still in English on the Swedish page).
 * Who calls it: the functions that turn the database's rows into the app's shapes (toListedStory,
 * the story page, the chapter, the preview and the landing passage), only for classics, so a member
 * who picks "Anonymous" as a pen name keeps it.
 * What it calls: the words in src/locales/<language>/authorNames.json, which arrive with the
 * language's own text, so nobody downloads a language they don't read; Intl.DisplayNames for the
 * language in brackets. English has nothing to translate. The server gives its own table for the
 * brackets, server/author-language-names.ts, because Intl is too slow there (S1-E1-20).
 */
import { rememberedTexts } from './otherLanguageTexts';

/** The descriptions the database holds, in lower case, and their key in authorNames.json. */
const descriptionKeys: Record<string, string> = {
  traditional: 'traditional',
  anonymous: 'anonymous',
  'unknown lyricist': 'unknownLyricist',
  'christian scripture': 'christian',
  'jewish scripture': 'jewish',
  'islamic scripture': 'islamic',
  'hindu scripture': 'hindu',
  'buddhist scripture': 'buddhist',
  'confucian scripture': 'confucian',
  'taoist scripture': 'taoist',
  'shinto scripture': 'shinto',
  'sikh scripture': 'sikh',
  'gnostic scripture': 'gnostic',
  'latter day saint scripture': 'latterDaySaint',
  "bahá'í scripture": 'bahai',
  'norse tradition': 'norse',
  'orphic tradition': 'orphic',
  'ancient egyptian religion': 'ancientEgyptian',
};

/** The languages that stand in brackets after a description, as in "Traditional (Polish)". */
const languagesInBrackets =
  'ang ar be ca ch cs cy da de en es fa fr ga gmh hr it ja kk ky la mh mi ms niu nl no non pap pl pt qu ro ru sm sv to uk zh'.split(
    ' ',
  );

/**
 * A language's name in the reader's language.
 *
 * @param englishName - the name in brackets ("Swedish")
 * @param language - the reader's language ("sv")
 * @returns "svenska", or null when the brackets hold something else ("Pali Canon", "16th century")
 */
function languageNameIn(englishName: string, language: string): string | null {
  const inEnglish = new Intl.DisplayNames('en', { type: 'language' });
  const code = languagesInBrackets.find((candidate) => inEnglish.of(candidate) === englishName);
  if (code === undefined) return null;
  const name = new Intl.DisplayNames(language, { type: 'language' }).of(code);
  // A browser that doesn't know the language answers with its code, which says nothing to a reader.
  return name === undefined || name === code ? null : name;
}

/**
 * Translates the description that stands for a classic's author.
 *
 * @param name - the author as the database gives it
 * @param language - the page's language; the browser's page itself by default
 * @param nameOfLanguage - turns the English name in the brackets into the page's language; the
 *   browser's own names by default
 * @returns "Traditionell (svenska)" for "Traditional (Swedish)" in Swedish; the name as it is for a
 *   real author, in English, and while a language has no words for it. Brackets that hold no language
 *   are English notes, so a translated description leaves them out.
 */
export function classicAuthorName(
  name: string,
  language: string = document.documentElement.lang,
  nameOfLanguage: (englishName: string, language: string) => string | null = languageNameIn,
): string {
  // Step 1: the language's words. English has none here, because the database is in English.
  const words = rememberedTexts(language, 'authorNames') as Record<string, string> | undefined;
  if (words === undefined) return name;
  // Step 2: the description and its brackets; anything else is a real name.
  const [, description = '', brackets] = /^([^()]+?)(?: \((.+)\))?$/.exec(name) ?? [];
  // Both apostrophes of "Bahá'í" count, the typed one and the printed one.
  const key = descriptionKeys[description.toLowerCase().replaceAll('’', "'")];
  const translated = words[key ?? ''];
  if (translated === undefined) return name;
  // Step 3: the language in brackets, in the reader's language too.
  const languageName = brackets === undefined ? null : nameOfLanguage(brackets, language);
  return languageName === null ? translated : `${translated} (${languageName})`;
}

/**
 * The writer's name as a page shows it: a member's as it is, a classic's author in the page's
 * language.
 *
 * @param writer - the writer as the database answers it; classic_author is a classic's record, null
 *   or missing for a member's story
 * @returns the name
 */
export function writerNameOnPage(writer: {
  display_name: string;
  classic_author?: object | null;
}): string {
  const isClassic = writer.classic_author !== null && writer.classic_author !== undefined;
  return isClassic ? classicAuthorName(writer.display_name) : writer.display_name;
}
