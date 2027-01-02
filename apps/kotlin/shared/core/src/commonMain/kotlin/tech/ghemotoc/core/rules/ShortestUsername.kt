/*
 * How short and how long a username can be (S1-E18-48; port of src/lib/shortestHandle.ts).
 *
 * Two characters are a whole name in Chinese, Japanese and Korean (作者), so two are enough there,
 * and three everywhere else. The database decides again in shortest_handle(); this only saves a
 * question that it would refuse anyway.
 * Who calls it: the join form and "New message" in :shared:ui.
 * contracts/rule-cases/username-length.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

/** The longest username, in characters. */
private const val LONGEST_USERNAME = 30

/** Chinese characters (々 and 〇 included), hiragana, katakana and whole Korean syllables. */
private val wholeNameInTwoCharacters = listOf(
    0x3005..0x3005,
    0x3007..0x3007,
    0x3041..0x3096,
    0x30A1..0x30FA,
    0x30FC..0x30FC,
    0x3400..0x4DBF,
    0x4E00..0x9FFF,
    0xAC00..0xD7A3,
    0xF900..0xFAFF,
    0x20000..0x323AF,
)

/** The fewest characters [username] may have: 2 when each one is Chinese, Japanese or Korean, otherwise 3. */
fun shortestUsername(username: String): Int {
    val characters = charactersOf(username)
    val isWholeNameInTwo = characters.isNotEmpty() &&
        characters.all { character -> wholeNameInTwoCharacters.any { character in it } }
    return if (isWholeNameInTwo) 2 else 3
}

/** True when [username] has too few characters to be one. */
fun isTooShortForUsername(username: String): Boolean = charactersOf(username).size < shortestUsername(username)

/** True when [username] has too many characters to be one. */
fun isTooLongForUsername(username: String): Boolean = charactersOf(username).size > LONGEST_USERNAME

/** The characters of [text] as whole numbers: a rare Chinese character takes two places in a Kotlin text. */
private fun charactersOf(text: String): List<Int> = buildList {
    var index = 0
    while (index < text.length) {
        val first = text[index]
        val second = text.getOrNull(index + 1)
        if (first.isHighSurrogate() && second != null && second.isLowSurrogate()) {
            add(0x10000 + ((first.code - 0xD800) shl 10) + (second.code - 0xDC00))
            index += 2
        } else {
            add(first.code)
            index += 1
        }
    }
}
