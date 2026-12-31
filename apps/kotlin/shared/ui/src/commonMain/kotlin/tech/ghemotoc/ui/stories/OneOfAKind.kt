/*
 * Keeps a mixed shelf from filling up with the same kind of work (S1-E16-39; Kotlin port of the
 * website's src/features/discovery/lib/oneOfAKind.ts: change that file first). The library holds
 * the Bible in many translations and the anthem of nearly every country.
 * Who calls it: shelfOf for Completed, and StoryShelfContent to count whether a shelf is too small.
 * What it calls next: nothing; it is plain and tested in OneOfAKindTest.
 */
package tech.ghemotoc.ui.stories

import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.JsonPrimitive

/** The words that name a Bible, in the languages the library holds it in. */
private val bibleWords = setOf(
    "bible", "biblia", "bibliei", "biblija", "bibel", "bibeln", "bíblia", "bijbel", "biblen",
)

/** "Testament", "Testamentet", "Testamentul": a part of the Bible in any of them. */
private const val TESTAMENT = "testament"

/** The kinds the library repeats. */
private enum class RepeatedKind { BIBLE, ANTHEM }

/** The kind the story belongs to, or null for a work of its own. */
private fun repeatedKindOf(story: StoryCardAnswer): RepeatedKind? {
    val anthemFlag = (story.writer.classicAuthor?.get("anthem_flag") as? JsonPrimitive)?.contentOrNull
    if (anthemFlag != null) return RepeatedKind.ANTHEM
    // Whole words only: "Bibliography" is no Bible.
    val words = story.title.lowercase().map { if (it.isLetter()) it else ' ' }.joinToString("").split(' ')
    return RepeatedKind.BIBLE.takeIf { words.any { it in bibleWords || it.startsWith(TESTAMENT) } }
}

/** The same stories in the same order, with at most one work of each repeated kind. */
fun oneOfAKind(stories: List<StoryCardAnswer>): List<StoryCardAnswer> {
    val seen = mutableSetOf<RepeatedKind>()
    return stories.filter { story ->
        val kind = repeatedKindOf(story)
        kind == null || seen.add(kind)
    }
}
