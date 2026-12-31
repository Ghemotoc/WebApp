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

/** Long enough for any title a shelf can show. */
private const val MOST_LETTERS_IN_NAME = 100

/**
 * Phones save no file when its name is over 255 bytes, and a Chinese or Bengali letter takes 3.
 * 200 leaves room for the ending and for a " (1)"; the website cuts at the same place
 * (src/lib/startOfFileName.ts).
 */
private const val MOST_BYTES_IN_NAME = 200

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
    val short = clean.startOfFileName().trimEnd('.', ' ')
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

/** The start of the name, cut between two letters and never between a letter and its marks. */
private fun String.startOfFileName(): String {
    var end = 0
    var bytes = 0
    repeat(MOST_LETTERS_IN_NAME) {
        val next = endOfLetter(end)
        bytes += substring(end, next).encodeToByteArray().size
        if (bytes > MOST_BYTES_IN_NAME) return take(end)
        end = next
    }
    return take(end)
}

/** Where the letter at [start] ends, with the marks that belong to it; an emoji stays whole. */
private fun String.endOfLetter(start: Int): Int {
    if (start >= length) return start
    var end = start + if (this[start].isHighSurrogate() && start + 1 < length) 2 else 1
    while (end < length && this[end].category in markCategories) end++
    return end
}
