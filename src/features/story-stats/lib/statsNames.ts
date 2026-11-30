/**
 * Names for the Story stats lists: a country in the page's language, and an edition's language
 * in that language itself ("Română", "English"), as board D22 writes them (story PREMIUM-4).
 * Who calls it: ../components/StatsPlaces.tsx and the CSV words. What it calls: the browser's
 * Intl.DisplayNames; when it can't name a code, the code itself is shown.
 */

/**
 * A country's name.
 *
 * @param code - the two-letter country code ("RO")
 * @param language - the page's language
 * @returns the name, such as "Romania"
 */
export function countryName(code: string, language: string): string {
  try {
    return new Intl.DisplayNames([language], { type: 'region' }).of(code) ?? code;
  } catch {
    return code;
  }
}

/**
 * A language's own name, with a capital first letter ("Română").
 *
 * @param code - the ISO 639-1 code ("ro")
 * @returns the name in that language
 */
export function ownLanguageName(code: string): string {
  try {
    const name = new Intl.DisplayNames([code], { type: 'language' }).of(code) ?? code;
    return name.charAt(0).toLocaleUpperCase(code) + name.slice(1);
  } catch {
    return code;
  }
}
