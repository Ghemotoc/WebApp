/**
 * The countries with researched safety contacts, and their names in the page's language (story
 * S1-E10-13a; decided 23 Oct 2026, Q9b: every country we have contacts for, Romania first).
 *
 * Who calls it: CountryPicker and SafetyContactsBlock. The names come from the browser's own list
 * (Intl.DisplayNames), so no country name is typed into the locale files.
 */

/**
 * Every country with rows in the safety_contacts table, Romania first: the ten in
 * content/safety-contacts.json, then the eleven that came with the other languages (S1-E10-38).
 * A migration that adds a country's contacts adds the country here in the same pull request:
 * e2e/safety-contacts.spec.ts compares this list with the table and fails when one is missing.
 * The apps keep the same list in SafetyCountries.kt (S1-E16-30); scripts/contracts/safety-countries.test.ts
 * fails when the two differ.
 */
export const coveredCountries = [
  ...['RO', 'GB', 'IE', 'US', 'CA', 'AU', 'NZ', 'SG', 'ZA', 'IN'],
  ...['SE', 'NO', 'DK', 'DE', 'AT', 'FR', 'ES', 'MX', 'IT', 'PT', 'BR'],
];

/**
 * A country's name in the page's language.
 *
 * @param countryCode - ISO 3166-1 alpha-2
 * @param language - the page's language code
 * @returns the name, or the code when the browser has no name for it
 */
export function countryName(countryCode: string, language: string): string {
  try {
    return new Intl.DisplayNames([language], { type: 'region' }).of(countryCode) ?? countryCode;
  } catch {
    return countryCode;
  }
}
