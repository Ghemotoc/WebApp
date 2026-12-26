/**
 * whole-number: writes a whole number the way a language does ("23,463", "23.463", "23 463")
 * without the browser's Intl.NumberFormat (S1-E1-20, bug of 26 Dec 2026).
 *
 * Why not Intl: Cloudflare gives one page answer 10 ms of computing time, and the first
 * Intl.NumberFormat on a new machine takes about 10 ms by itself. The home page then answered with
 * Cloudflare's error 1102 instead of the page. The rules below are the ones Intl uses; the unit
 * test compares the two for every language of the site.
 *
 * Who calls it: src/features/landing-pages/lib/classicsCount.ts (the home and landing pages, on the
 * server and in the browser) and server/llms-txt.ts. What it calls next: nothing.
 */

/** How a language groups the digits of a number. */
interface DigitGrouping {
  /** What stands between two groups of three digits. */
  separator: string;
  /** The shortest number, in digits, that is split into groups. */
  shortestLength: number;
}

/** A space that never breaks over two lines: Swedish and Norwegian. */
const noBreakSpace = '\u00a0';

/** The narrow space that never breaks over two lines: French. */
const narrowNoBreakSpace = '\u202f';

/** English, and any language without a row below. */
const englishGrouping: DigitGrouping = { separator: ',', shortestLength: 4 };

/** The other languages of the site. Spanish and Italian leave four digits together ("4475"). */
const groupings: Record<string, DigitGrouping> = {
  ro: { separator: '.', shortestLength: 4 },
  sv: { separator: noBreakSpace, shortestLength: 4 },
  nb: { separator: noBreakSpace, shortestLength: 4 },
  da: { separator: '.', shortestLength: 4 },
  de: { separator: '.', shortestLength: 4 },
  fr: { separator: narrowNoBreakSpace, shortestLength: 4 },
  es: { separator: '.', shortestLength: 5 },
  it: { separator: '.', shortestLength: 5 },
  pt: { separator: '.', shortestLength: 4 },
};

/**
 * A whole number as the language writes it.
 *
 * @param number - a whole number, zero or more
 * @param language - the site's language code ("en", "sv")
 * @returns the number with the language's sign between the thousands
 */
export function wholeNumberWords(number: number, language: string): string {
  const digits = String(number);
  const { separator, shortestLength } = groupings[language] ?? englishGrouping;
  if (digits.length < shortestLength) return digits;
  // A separator goes before every group of three digits that ends the number, never at its start.
  return digits.replace(/\B(?=(\d{3})+$)/g, separator);
}
