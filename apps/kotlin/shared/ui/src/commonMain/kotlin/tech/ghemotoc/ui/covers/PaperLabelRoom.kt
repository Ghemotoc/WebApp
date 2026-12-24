/*
 * How large a title is on a cover and how much of the cover its paper label takes (S1-E16-17a;
 * Sasha, 23 Dec 2026, 12:36 UTC; S1-E3-21). A title too long for its label first takes the label's
 * margins, then the label grows up to the cover, and past that the title gets smaller. A word never
 * breaks (Robert, 24 Dec 2026, 18:07 UTC: past the limit "the text size just becomes smaller").
 * Who calls it: PaperLabel and BigTitle in StoryCover.kt, which measure the words.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.covers

/** How much smaller each try is, and the smallest one. */
private const val STEP_DOWN = 0.04
private const val SMALLEST_STEP = 0.3

/** The label's width and the margin beside its words, both as a percentage of the cover's width. */
data class LabelRoom(val width: Double, val edge: Double) {
    /** What is left for the words. */
    val words: Double get() = width - 2 * edge
}

/** The label as the website draws it (index.css, .cover-label). */
private val NORMAL = LabelRoom(width = 80.8, edge = 4.0)

/** The rooms of a paper label: the website's, then almost no margin, then nearly the whole cover. */
val LABEL_ROOMS: List<LabelRoom> = listOf(NORMAL, NORMAL.copy(edge = 1.0), LabelRoom(width = 97.0, edge = 1.0))

/** Where a title stands. @property step what its size is multiplied by, 1 at most. */
data class TitlePlace(val step: Double, val room: LabelRoom)

/**
 * The largest title that fits, in the first room that holds it at that size.
 *
 * @param rooms the rooms to try, the preferred one first.
 * @param holds says whether a room holds the whole title and the writer's line at a step.
 * @return the smallest title in the last room when nothing holds it.
 */
fun titlePlaceFor(rooms: List<LabelRoom>, holds: (step: Double, room: LabelRoom) -> Boolean): TitlePlace {
    var step = 1.0
    while (step > SMALLEST_STEP) {
        rooms.firstOrNull { holds(step, it) }?.let { return TitlePlace(step, it) }
        step -= STEP_DOWN
    }
    return TitlePlace(SMALLEST_STEP, rooms.last())
}
