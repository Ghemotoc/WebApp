/*
 * The countries with checked help numbers (S1-E16-30), as src/features/safety/lib/countries.ts lists
 * them for the website. The numbers themselves come only from the database.
 * Who calls it: the country list on the Report sheet (SafetyCountryPicker).
 * What it calls next: nothing. scripts/contracts/safety-countries.test.ts fails when the two lists
 * differ, so a country is added to both in the same pull request.
 */
package tech.ghemotoc.data

/** Every covered country, Romania first. */
val coveredCountries: List<String> = listOf(
    "RO", "GB", "IE", "US", "CA", "AU", "NZ", "SG", "ZA", "IN",
    "SE", "NO", "DK", "DE", "AT", "FR", "ES", "MX", "IT", "PT", "BR",
)
