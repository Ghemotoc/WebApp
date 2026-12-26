/**
 * classicsCount: fills {{classicsCount}} in landing and home page copy with how many classics a
 * visitor can open, written for the language ("4,475" in English, "4.475 de" in Romanian), so
 * copy says a real number instead of "thousands" (LANDING-FIX-1a; Robert approved the landing
 * proposals, 14 Dec 2026, 09:15 UTC).
 *
 * Who calls it: lib/brandWords.ts (landing pages), LandingStay and WebsiteHomePage (the home
 * page's cards and answers) and server/website-head.ts (the home page's first HTML).
 * What it calls: src/lib/whole-number.ts; the number comes from landing_classics_count() through
 * api/landingPages.ts or hooks/useClassicsCount.ts.
 */
import { wholeNumberWords } from '../../../lib/whole-number';

/** The token staff write in copy where the number goes. */
export const classicsCountToken = '{{classicsCount}}';

/** What the token says while the number is unknown or zero, by language. */
const wordsWithoutANumber: Record<string, string> = {
  en: 'thousands of',
  ro: 'mii de',
  sv: 'tusentals',
  nb: 'tusenvis av',
  da: 'tusindvis af',
  de: 'Tausende',
  fr: 'des milliers de',
  es: 'miles de',
  it: 'migliaia di',
  pt: 'milhares de',
};

/**
 * The number as the language writes it before a noun. Romanian puts "de" after a number whose
 * last two digits are 00 or 20 to 99, once it is 20 or more ("4.475 de clasici", "19 clasici").
 *
 * @param count - how many classics
 * @param language - the copy's language ("en", "ro", "sv")
 * @returns the words that replace the token
 */
export function classicsCountWords(count: number | null, language: string): string {
  // Step 1: no number yet: say "thousands of" rather than "0" or a raw token.
  if (count === null || count <= 0) return wordsWithoutANumber[language] ?? 'thousands of';
  // Step 2: the number with the language's thousands separator.
  const number = wholeNumberWords(count, language);
  if (language !== 'ro') return number;
  // Step 3: the Romanian "de" (grammar rule for numbers before a noun).
  const lastTwo = count % 100;
  const takesDe = count >= 20 && (lastTwo === 0 || lastTwo >= 20);
  return takesDe ? `${number} de` : number;
}

/**
 * Fills every {{classicsCount}} in a text. Where the token starts a sentence, the words start
 * with a capital ("Thousands of classics…").
 *
 * @param text - copy that may hold the token
 * @param count - how many classics, or null while unknown
 * @param language - the copy's language
 * @returns the text with the number in place of each token
 */
export function fillClassicsCount(text: string, count: number | null, language: string): string {
  if (!text.includes(classicsCountToken)) return text;
  const words = classicsCountWords(count, language);
  return text.replace(
    /([.!?]\s+)?\{\{classicsCount\}\}/g,
    (_match: string, sentenceEnd: string | undefined, offset: number) => {
      // A token at the very start, or right after a full stop, starts a sentence.
      const startsSentence = offset === 0 || typeof sentenceEnd === 'string';
      if (!startsSentence) return words;
      const capital = words.charAt(0).toUpperCase() + words.slice(1);
      return typeof sentenceEnd === 'string' ? sentenceEnd + capital : capital;
    },
  );
}
