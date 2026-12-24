/**
 * What a landing page is asked for with, and which of its languages a reader gets
 * (story S1-E18-21; LOCALISE-2: one text missing means the whole English page).
 *
 * Why one place: the server asks for a page's first answers ahead of the browser, and an answer is
 * used only when both asked exactly the same thing (src/lib/startDataFormat.ts).
 * Who calls it: src/features/landing-pages/ (the page itself), server/start-data.ts (the answers
 * sent along) and server/landing-preview.ts (the first HTML).
 * What it calls: nothing but the list of the site's languages.
 */
import { isInterfaceLanguage, type InterfaceLanguage } from '../schemas/interfaceLanguages';

/** The arguments of the database function landing_page(). */
export interface LandingPageArguments {
  [argument: string]: string | undefined;
  page_slug: string;
  wanted_language?: string;
}

/**
 * The arguments for one page and one reader. Every answer holds Romanian and English, so those
 * two readers ask the same question and share one answer.
 *
 * @param slug - the address part after /c/
 * @param language - the reader's language, such as "sv"
 * @returns the arguments; the language only when the answer depends on it
 */
export function landingPageArguments(slug: string, language: string): LandingPageArguments {
  if (language === 'ro' || language === 'en') return { page_slug: slug };
  return { page_slug: slug, wanted_language: language };
}

/**
 * The language a page is shown in to one reader.
 *
 * @param pageLanguages - the languages the page can be read in ("languages" of landing_page());
 *   left out by an answer from before S1-E18-21, which had Romanian and English
 * @param language - the reader's language
 * @returns the reader's language when the page has it, English otherwise
 */
export function landingLanguageShown(
  pageLanguages: readonly string[] | undefined,
  language: string,
): InterfaceLanguage {
  const hasIt = (pageLanguages ?? ['en', 'ro']).includes(language);
  return hasIt && isInterfaceLanguage(language) ? language : 'en';
}
