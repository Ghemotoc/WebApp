/*
 * Letters without their accents, so "Fantezie" finds "fantezie" and "osterrike" finds "Österrike"
 * (S1-E16-35).
 * Who calls it: StoryTags for tags that look alike, and the lists of languages and countries.
 * What it calls next: nothing. Kotlin has no such function for every phone, so this is a table of
 * the Latin letters; letters of other alphabets stay as they are.
 */
package tech.ghemotoc.data

/** Each plain letter with its accented forms, in lower case. */
private val accentedForms = mapOf(
    "a" to "àáâãäåāăąǎ",
    "c" to "çćĉċč",
    "d" to "ďđ",
    "e" to "èéêëēĕėęěẽ",
    "g" to "ĝğġģ",
    "h" to "ĥħ",
    "i" to "ìíîïĩīĭįı",
    "j" to "ĵ",
    "k" to "ķ",
    "l" to "ĺļľŀł",
    "n" to "ñńņňŉ",
    "o" to "òóôõöøōŏőǒ",
    "r" to "ŕŗř",
    "s" to "śŝşšș",
    "t" to "ţťŧț",
    "u" to "ùúûüũūŭůűųǔ",
    "w" to "ŵẁẃẅ",
    "y" to "ýÿŷ",
    "z" to "źżž",
    "ae" to "æ",
    "oe" to "œ",
    "ss" to "ß",
)

/** The same table the other way round. */
private val plainForm: Map<Char, String> =
    accentedForms.flatMap { (plain, accented) -> accented.map { it to plain } }.toMap()

/** The text in lower case without accents; also without the loose accents some keyboards type after a letter. */
fun String.inPlainLetters(): String = buildString {
    for (letter in this@inPlainLetters.lowercase()) {
        if (letter in '\u0300'..'\u036F') continue
        append(plainForm[letter] ?: letter)
    }
}
