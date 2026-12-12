/**
 * The long-word pseudo-locale: a test language that makes every interface text about 40% longer
 * and ends it with one long unbroken word, so the end-to-end run can see which screens cut, clip,
 * overlap or scroll sideways when the words grow (NEWLOOK-QA; Robert's size and fit rules, 11 Dec
 * 2026, "Checks the builder runs", item 1: Romanian alone runs about 30% longer than English).
 *
 * How it switches on: only in a development build or a build made with VITE_PSEUDO_LOCALE=true
 * (playwright.config.ts sets it for the end-to-end build; Cloudflare's staging and production
 * builds never do), and then only for a browser that asks for it, with "pseudo-locale" set to "on"
 * in localStorage or ?pseudo=1 in the address. Anywhere else isPseudoLocaleOn() is false and
 * nothing here runs; createI18n checks the build first, so staging and production bundles leave
 * this file's code out altogether.
 * Who calls it: src/lib/i18n.ts (createI18n adds pseudoLocalePostProcessor when it is on), and the
 * end-to-end helpers, which read PSEUDO_LOCALE_STORAGE_KEY (e2e/size-and-fit.spec.ts).
 * What it calls: nothing but the browser's localStorage and address.
 */

/** The localStorage key a test sets to "on" to ask for the pseudo-locale. */
export const PSEUDO_LOCALE_STORAGE_KEY = 'pseudo-locale';

/** The address parameter that asks for it too (?pseudo=1), for a person checking by hand. */
export const PSEUDO_LOCALE_QUERY_PARAMETER = 'pseudo';

/** The i18next post-processor's name, used in createI18n's postProcess option. */
export const PSEUDO_LOCALE_PROCESSOR_NAME = 'pseudoLocale';

/**
 * The letters the long word is made of: Romanian letters with comma below (CLAUDE.md rule 4) and
 * other accented Latin letters, so a font that lacks one shows up too. No ß: capitals would turn it
 * into two letters and the length would drift.
 */
const longWordLetters = 'șțăîâéñüøå';

/** The longest padding word, in letters (see longWord). */
const longestPaddingWord = 18;

/** How much longer each text gets: 40% (the size and fit rules, item 1). */
const growth = 0.4;

/**
 * Says whether this build may use the pseudo-locale at all.
 *
 * @returns true in `npm run dev` and in a build made with VITE_PSEUDO_LOCALE=true; false in every
 *   staging and production build, so a real reader can never switch it on
 */
export function isPseudoLocaleAllowed(): boolean {
  return import.meta.env.DEV || import.meta.env.VITE_PSEUDO_LOCALE === 'true';
}

/**
 * Says whether this browser asked for the pseudo-locale.
 *
 * @param storage - where the flag is kept (window.localStorage in the app)
 * @param search - the address's query string, for example "?pseudo=1"
 * @returns true when either asks for it
 */
export function isPseudoLocaleRequested(
  storage: Pick<Storage, 'getItem'>,
  search: string,
): boolean {
  // Step 1: the flag a test puts in localStorage before the page loads.
  if (storage.getItem(PSEUDO_LOCALE_STORAGE_KEY) === 'on') return true;
  // Step 2: the address parameter, for a quick look by hand.
  return new URLSearchParams(search).get(PSEUDO_LOCALE_QUERY_PARAMETER) === '1';
}

/**
 * Says whether createI18n should lengthen every text: the build allows it and the browser asked.
 *
 * @returns false outside a browser, and false when localStorage can't be read (private modes)
 */
export function isPseudoLocaleOn(): boolean {
  if (!isPseudoLocaleAllowed() || typeof window === 'undefined') return false;
  try {
    return isPseudoLocaleRequested(window.localStorage, window.location.search);
  } catch {
    // A browser that refuses localStorage simply gets the real text.
    return false;
  }
}

/**
 * Builds the long words that pad a text.
 *
 * @param length - how many characters it needs
 * @returns that many characters: letters cycling through longWordLetters, in words of at most
 *   longestPaddingWord letters
 */
function longWord(length: number): string {
  let word = '';
  for (let index = 0; index < length; index += 1) {
    // Every 19th character is a space, so no padding word is longer than 18 letters: as long as
    // a long real compound ("Datenschutzerklärung"), never one 80-letter word no language has,
    // which would test the padding rather than the layout. Never a space at the very end.
    const isBreak = (index + 1) % (longestPaddingWord + 1) === 0 && index !== length - 1;
    word += isBreak ? ' ' : longWordLetters[index % longWordLetters.length];
  }
  return word;
}

/**
 * Says whether a text is left as it is: empty, without a single letter (a middot, a number), or
 * an address a link or a redirect needs exactly.
 *
 * @param text - the translated text
 * @returns true to leave it alone
 */
function isLeftAlone(text: string): boolean {
  if (text.trim() === '') return true;
  if (!/\p{L}/u.test(text)) return true;
  return /^(https?:|mailto:|\/)/.test(text.trim());
}

/**
 * Lengthens one interface text the way the pseudo-locale shows it: in square brackets, so a cut
 * end is easy to spot, with one long unbroken word before the closing bracket. The brackets, the
 * space and the word together add about 40% of the text's length, and at least two letters.
 *
 * @param text - the translated text, after interpolation
 * @returns the longer text, or the same text when it is left alone
 */
export function lengthenForPseudoLocale(text: string): string {
  if (isLeftAlone(text)) return text;
  // The brackets and the space take three of the added characters; the word takes the rest.
  const addedLength = Math.ceil(text.length * growth);
  const wordLength = Math.max(2, addedLength - 3);
  return `[${text} ${longWord(wordLength)}]`;
}

/**
 * The i18next post-processor: runs lengthenForPseudoLocale on every translated string.
 * Values that aren't strings (returnObjects lists) pass through, because i18next calls it again
 * for each string inside them.
 */
export const pseudoLocalePostProcessor = {
  type: 'postProcessor' as const,
  name: PSEUDO_LOCALE_PROCESSOR_NAME,
  process(value: unknown): unknown {
    return typeof value === 'string' ? lengthenForPseudoLocale(value) : value;
  },
};
