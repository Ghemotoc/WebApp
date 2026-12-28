/*
 * The name of a downloaded classic's file (S1-E16-32; board B29b shows "Les Miserables.epub";
 * Kotlin port of classicFileName() in the website's src/features/classic-download/lib/classicBook.ts).
 * contracts/rule-cases/book-file.json holds the cases that both pass.
 * Who calls it: ClassicBookMaker.
 * What it calls next: decomposed() and composed() of each platform.
 */
package tech.ghemotoc.ui.bookfile

import tech.ghemotoc.ui.platform.composed
import tech.ghemotoc.ui.platform.decomposed

/** Letters no computer allows in a file's name, and control characters. */
private val lettersNotInFileNames = Regex("[\\\\/:*?\"<>|\\x00-\\x1f]")

private val spaces = Regex("\\s+")

/** Long enough for any title a shelf can show, short enough for every system. */
private const val LONGEST_FILE_NAME = 100

/** Where Unicode keeps the Latin letters with their marks (U+00C0 to U+024F, U+1E00 to U+1EFF). */
private val latinLetters = listOf('A'..'Z', 'a'..'z', '\u00C0'..'\u024F', '\u1E00'..'\u1EFF')

private val markCategories =
    setOf(CharCategory.NON_SPACING_MARK, CharCategory.COMBINING_SPACING_MARK, CharCategory.ENCLOSING_MARK)

/**
 * The file's name with its ending.
 *
 * @param chapterName "Chapter 3" for a file with one chapter, else null.
 * @param ending "epub" or "pdf".
 */
fun classicFileName(title: String, chapterName: String?, ending: String): String {
    val words = if (chapterName == null) title else "$title, $chapterName"
    val clean = words.withoutLatinAccents().replace(lettersNotInFileNames, " ").replace(spaces, " ").trim()
    val short = clean.firstLetters(LONGEST_FILE_NAME).trimEnd('.', ' ')
    return "${short.ifEmpty { "book" }}.$ending"
}

/** Only Latin letters lose their marks: in Hindi or Arabic the marks are part of the word. */
private fun String.withoutLatinAccents(): String {
    var isAfterLatin = false
    val kept = decomposed().filter { character ->
        if (character.category in markCategories) return@filter !isAfterLatin
        isAfterLatin = latinLetters.any { character in it }
        true
    }
    return kept.composed()
}

/** The first [count] letters; a letter of two Kotlin characters, such as an emoji, stays whole. */
private fun String.firstLetters(count: Int): String {
    var end = 0
    repeat(count) {
        if (end < length) end += if (this[end].isHighSurrogate() && end + 1 < length) 2 else 1
    }
    return take(end)
}
