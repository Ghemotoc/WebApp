/*
 * How many words a chapter has while it is being written (S1-E16-13).
 * Who calls it: the editor's toolbar and Compare versions.
 * What it calls next: nothing. The database counts the same way in count_words(), whose number the
 * lists show; both must change together.
 */
package tech.ghemotoc.ui.write



/** A picture or a card: its description isn't part of the story. */
private val pictureOrCard = Regex("""!\[((?:[^]\\]|\\.)*)]\((picture|embed):[0-9a-f-]{36}\)""")

/** A footnote with its words. */
private val footnote = Regex("""\[((?:[^]\\]|\\.)*)]\(footnote:\)""")

/** The words in [markdown], without its marks, pictures, cards and footnotes. */
fun wordCount(markdown: String): Int {
    val written = footnote.replace(pictureOrCard.replace(markdown, " "), " ")
    var count = 0
    var isInWord = false
    for (character in written) {
        val belongsToWord = character.isLetterOrDigit() || character == '\''
        if (belongsToWord && !isInWord) count++
        isInWord = belongsToWord
    }
    return count
}
