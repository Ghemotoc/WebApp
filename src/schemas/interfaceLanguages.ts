/**
 * The one list of interface languages the app knows, shared by the screens, the Pages Functions
 * and the forms' zod schemas (bundle MARKETS-2, part a; story S1-E11-31).
 *
 * Why one list: before MARKETS-2 the pair "ro, en" was written out in about 37 places, so adding a
 * language meant finding them all. Now a screen, a form or a server reads this file, and the
 * database reads its twin, public.interface_language_codes() (its newest version is in
 * supabase/migrations/20270205101358_s1_e18_01_ten_languages.sql). Change both together, and add
 * the language's text file (src/lib/other-languages/) and its name (common.json, language.<code>).
 *
 * Two lists, because knowing a language is not the same as having its text:
 * - interfaceLanguages: every language a person may pick once staff open it (Robert, 23 Dec 2026,
 *   06:45 UTC: Swedish, Norwegian, Danish, German, French, Spanish, Italian and Portuguese beside
 *   English and Romanian). Spanish and Portuguese are one international text each, so a browser set
 *   to es-MX or pt-BR reads es or pt. Whether a language is open is the `languages` table's status,
 *   read by useOpenInterfaceLanguages(); a closed language shows nowhere.
 * - writtenLanguages: the languages that have every text written: the locale files, the emails and
 *   the legal texts. Any other language falls back to English, key by key (the brief: "Until a
 *   file lands, the language stays closed and falls back to English").
 * Who calls it: src/lib/i18n.ts, the language menus, src/schemas/*.ts and server/*.ts.
 * What it calls: nothing.
 */

/** Every interface language, in the order the language menus list them. */
export const interfaceLanguages = [
  'en',
  'ro',
  'sv',
  'nb',
  'da',
  'de',
  'fr',
  'es',
  'it',
  'pt',
] as const;

/** One interface language code (BCP 47: nb is Norwegian Bokmål, the only Norwegian we ship). */
export type InterfaceLanguage = (typeof interfaceLanguages)[number];

/**
 * The languages certificates and other database texts are written in. Emails have their own list
 * (server/email-texts.ts, S1-E18-03).
 */
export const writtenLanguages = ['ro', 'en'] as const;

/** A language with every text written. */
export type WrittenLanguage = (typeof writtenLanguages)[number];

/**
 * Says whether a value is one of the interface languages.
 *
 * @param value - anything: a stored value, a column, a drop-down value
 * @returns true for a code in interfaceLanguages
 */
export function isInterfaceLanguage(value: unknown): value is InterfaceLanguage {
  return interfaceLanguages.includes(value as InterfaceLanguage);
}

/**
 * The page's language as one of the list, for a form that sends it to our server.
 *
 * @param language - i18n.language
 * @returns the language, or English for a code that isn't on the list
 */
export function interfaceLanguageOf(language: string): InterfaceLanguage {
  return isInterfaceLanguage(language) ? language : 'en';
}

/**
 * The written language to use for a person's language: their own when its texts exist, English
 * otherwise (brief MARKETS-2: a language without its files falls back to English). No language at
 * all, or a value that isn't a language, keeps the app's first-visit default, Romanian, as every
 * caller did before MARKETS-2.
 *
 * @param language - a language code, or null when none is known
 * @returns 'ro' or 'en'
 */
export function writtenLanguageFor(language: string | null | undefined): WrittenLanguage {
  // Step 1: a language with its own texts is used as it is.
  if (language === 'ro' || language === 'en') return language;
  // Step 2: a known language without them (Swedish, for example) reads in English.
  if (isInterfaceLanguage(language)) return 'en';
  // Step 3: nothing known: the default, Romanian.
  return 'ro';
}
