/**
 * findLanguages: which languages match what somebody types under "Find a language" (Robert,
 * 31 Dec 2026, 23:44 UTC: "Everything else disappears and it's only that language that they type").
 *
 * It matches the start of any word, in the page's language and in the language's own name ("sve"
 * finds Swedish), and ignores capitals and accents.
 * Who calls it: LanguageFinder. What it calls: Intl.DisplayNames, for the own name only; the names
 * on the page always come from our list.
 */
import type { ListedLanguage } from '../api/characterNames';

/**
 * Text without capitals and accents, so "espanol" finds "Español".
 *
 * @param text - any text
 * @returns the plain text
 */
function plain(text: string): string {
  return text
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toLowerCase()
    .trim();
}

/**
 * A language's own name ("svenska").
 *
 * @param code - the language's code, or null
 * @returns the name, or nothing when the browser doesn't know it
 */
function ownNameOf(code: string | null): string {
  if (code === null) return '';
  try {
    return new Intl.DisplayNames([code], { type: 'language' }).of(code) ?? '';
  } catch {
    // A code the browser refuses only loses this extra way to find the language.
    return '';
  }
}

/**
 * Finds the languages that match.
 *
 * @param languages - the languages in the page's order
 * @param typed - what somebody typed
 * @returns the matches in the same order; every language when nothing is typed. "We're not sure"
 *   has no name to match, so it shows only then
 */
export function findLanguages(languages: ListedLanguage[], typed: string): ListedLanguage[] {
  const wanted = plain(typed);
  if (wanted === '') return languages;
  return languages.filter(({ label, code }) => {
    if (label === null) return false;
    // A space in front of every word lets one search find the start of any of them.
    const words = ` ${plain(`${label} ${ownNameOf(code)}`).replaceAll(/[^\p{L}\p{N}]+/gu, ' ')}`;
    return words.includes(` ${wanted}`);
  });
}
