/*
 * How much of the cover its paper label takes (S1-E16-17a; Sasha, 23 Dec 2026, 12:36 UTC): a
 * title is never smaller than 11, so a word too long for the label first takes the label's
 * margins, then the label grows up to the cover, and only then the word breaks.
 * Who calls it: PaperLabel in StoryCover.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.covers



/** The label's width and the margin beside its words, both as a percentage of the cover's width. */
data class LabelRoom(val width: Double, val edge: Double) {
    /** What is left for the words. */
    val words: Double get() = width - 2 * edge
}

/** The label as the website draws it (index.css, .cover-label). */
private val NORMAL = LabelRoom(width = 80.8, edge = 4.0)

/** The same label with almost no margin. */
private val TIGHT = NORMAL.copy(edge = 1.0)

/** As wide as the cover, but for a sliver of its pattern at both sides. */
private val WHOLE_COVER = LabelRoom(width = 97.0, edge = 1.0)

/**
 * The first label that holds the title.
 *
 * @param longestWord the widest word at the title's size, as a percentage of the cover's width.
 * @param fits says whether the whole title is low enough when its lines are this wide.
 * @return the widest label when none holds it; the word then breaks.
 */
fun labelRoomFor(longestWord: Double, fits: (LabelRoom) -> Boolean): LabelRoom =
    listOf(NORMAL, TIGHT, WHOLE_COVER).firstOrNull { longestWord <= it.words && fits(it) } ?: WHOLE_COVER
