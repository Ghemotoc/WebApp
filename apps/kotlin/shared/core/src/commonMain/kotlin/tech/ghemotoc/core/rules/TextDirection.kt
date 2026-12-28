/*
 * Which languages are written from right to left (S1-E16-32; Kotlin port of the website's
 * src/lib/text-direction.ts, bundle RTL-1).
 * contracts/rule-cases/text-direction.json holds the cases that both pass.
 * Who calls it: the file of a downloaded classic, whose pages say which way they run.
 * What it calls next: nothing.
 */
package tech.ghemotoc.core.rules

/**
 * The languages by their primary subtag: two letters where ISO 639-1 has a code, three for the rest.
 * Dari is "prs", or "fa-AF" as a region of Persian; "iw" and "ji" are old codes of Hebrew and Yiddish.
 */
private val rightToLeftLanguages = setOf(
    "ar", "arc", "arz", "ckb", "dv", "fa", "glk", "he", "iw", "ji", "lrc",
    "mzn", "nqo", "pnb", "prs", "ps", "sd", "syr", "ug", "ur", "yi",
)

/** The scripts, for a tag that names its script ("ku-Arab"). */
private val rightToLeftScripts = setOf("arab", "hebr", "syrc", "thaa", "nkoo")

/** How long a script's name is in a language tag. */
private const val SCRIPT_LENGTH = 4

/**
 * Whether text in a language runs from right to left.
 *
 * @param languageTag a BCP 47 tag, such as "he", "fa-AF" or "ku-Arab".
 */
fun isRightToLeft(languageTag: String): Boolean {
    val subtags = languageTag.lowercase().split('-', '_')
    // A named script decides first: Kurdish turns in Arabic letters and doesn't in Latin ones.
    val script = subtags.drop(1).firstOrNull { it.length == SCRIPT_LENGTH }
    return if (script != null) script in rightToLeftScripts else subtags.first() in rightToLeftLanguages
}
