/*
 * Tests for the rules per interface language (S1-E18-15). The first group mirrors the website's
 * tests of firstVisitLanguageOf(); the numbers are what Intl.NumberFormat writes.
 */
package tech.ghemotoc.core.rules

import kotlin.test.Test
import kotlin.test.assertEquals

/** Which language a phone gets, and how numbers look in it. */
class LanguageRulesTest {
    private val offered = listOf("en", "ro", "sv", "nb", "da")

    private fun languageOf(vararg phone: String) = appLanguageFor(phone.toList(), offered)

    @Test
    fun aPhoneGetsItsFirstLanguageTheAppsHave() {
        assertEquals("sv", languageOf("sv-SE", "en-GB"))
        assertEquals("ro", languageOf("ro-RO"))
        assertEquals("da", languageOf("fi-FI", "da-DK", "en-US"))
    }

    @Test
    fun bothNorwegiansReadBokmal() {
        assertEquals("nb", languageOf("no"))
        assertEquals("nb", languageOf("nn-NO"))
        assertEquals("nb", languageOf("nb-NO"))
    }

    @Test
    fun aPhoneInAnotherLanguageGetsEnglish() {
        assertEquals("en", languageOf("fi-FI"))
        assertEquals("en", languageOf())
    }

    @Test
    fun aLanguageThatIsStillClosedIsNotPicked() = assertEquals("en", languageOf("de-DE"))

    @Test
    fun aCountryOrAnAlphabetDoesNotChangeTheLanguage() {
        assertEquals("es", appLanguageFor(listOf("es-MX"), listOf("en", "es")))
        assertEquals("pt", appLanguageFor(listOf("pt_BR"), listOf("en", "pt")))
        assertEquals("sv", languageOf("sv-Latn-FI"))
    }

    @Test
    fun digitsAreGroupedTheWayEachLanguageDoes() {
        assertEquals("32,400", groupedNumber(32_400, "en"))
        assertEquals("1.032.400", groupedNumber(1_032_400, "ro"))
        assertEquals("1\u00A0234", groupedNumber(1_234, "sv"))
        assertEquals("12\u00A0345", groupedNumber(12_345, "nb"))
        assertEquals("1.234", groupedNumber(1_234, "da"))
        assertEquals("1\u202F234", groupedNumber(1_234, "fr"))
        assertEquals("400", groupedNumber(400, "en"))
    }

    @Test
    fun spanishAndItalianGroupFromFiveDigits() {
        assertEquals("1234", groupedNumber(1_234, "es"))
        assertEquals("12.345", groupedNumber(12_345, "it"))
    }

    @Test
    fun onlyEnglishWritesADecimalPoint() {
        assertEquals("0.25", decimalText("0.25", "en"))
        assertEquals("0,25", decimalText("0.25", "da"))
    }
}
