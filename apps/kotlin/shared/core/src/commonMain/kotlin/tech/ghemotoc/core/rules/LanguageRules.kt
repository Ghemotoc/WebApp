/*
 * What the apps do differently per interface language (S1-E18-15): which language a phone gets, and
 * how that language writes numbers.
 * Who calls it: both phones' AppChoices, interfaceLanguageFor() for every screen, and the screens
 * that write a count or an amount.
 * What it calls next: AppLanguages, the one list of languages the apps have.
 */
package tech.ghemotoc.core.rules

import tech.ghemotoc.core.AppLanguages

/** Phone language codes that mean one of our languages under another name. */
private val otherNames = mapOf("no" to "nb", "nn" to "nb")

/** Digits stand in groups of three. */
private const val DIGIT_GROUP = 3

/** Spanish and Italian write 1234 without a separator and 12.345 with one. */
private const val FIRST_GROUPED_LENGTH = 5

/** A space that never ends a line, so a number stays in one piece. */
private const val NO_BREAK_SPACE = "\u00A0"

/** The narrow one French uses. */
private const val NARROW_NO_BREAK_SPACE = "\u202F"

/**
 * Our name for the language of a phone's [tag]: "sv-SE" is "sv", "no" and "nn-NO" are "nb".
 *
 * @return the code, whether the apps have that language or not.
 */
fun languageCodeOf(tag: String): String {
    val code = tag.lowercase().substringBefore('-').substringBefore('_')
    return otherNames[code] ?: code
}

/**
 * The app's language on a phone: its first language the apps have, else English. The website's rule
 * for a first visit is the same (firstVisitLanguageOf() in src/lib/language-preference.ts, LANG-3).
 *
 * @param phoneLanguages the phone's languages, most wanted first ("sv-SE", "en-GB").
 * @param offered the languages the apps have.
 */
fun appLanguageFor(phoneLanguages: List<String>, offered: List<String> = AppLanguages.codes): String =
    phoneLanguages.map(::languageCodeOf).firstOrNull { it in offered } ?: AppLanguages.DEFAULT

/** [number] with its digits in groups: "32,400" in English, "32.400" in Romanian, "32 400" in Swedish. */
fun groupedNumber(number: Int, language: String): String {
    val digits = number.toString()
    val staysWhole = language in setOf("es", "it") && digits.length < FIRST_GROUPED_LENGTH
    if (staysWhole) return digits
    return digits.reversed().chunked(DIGIT_GROUP).joinToString(groupSeparator(language)).reversed()
}

/** What stands between two groups of digits. */
private fun groupSeparator(language: String): String = when (language) {
    "en" -> ","
    "sv", "nb" -> NO_BREAK_SPACE
    "fr" -> NARROW_NO_BREAK_SPACE
    else -> "."
}

/** A number's text, such as "1.5", with the decimal sign of [language]: a comma everywhere but in English. */
fun decimalText(number: String, language: String): String =
    if (language == "en") number else number.replace('.', ',')

/**
 * The value for the language [code] in one of the website's own forms, such as ConsentRequest.Language;
 * English for a language that form doesn't have.
 */
inline fun <reified Language : Enum<Language>> formLanguageOf(code: String): Language {
    val languages = enumValues<Language>()
    return languages.firstOrNull { it.name == code.uppercase() } ?: languages.first { it.name == "EN" }
}
