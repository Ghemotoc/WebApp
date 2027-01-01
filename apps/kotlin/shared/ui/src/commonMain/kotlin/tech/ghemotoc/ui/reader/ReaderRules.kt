/*
 * How far through a chapter the reader is, and what follows from it (APPS-HUB-3; the website's
 * src/features/reading/lib/readingProgress.ts and useSavedPlace.ts).
 * Who calls it: ReaderScreen, the reader's foot and ReaderLoader.
 * What it calls next: nothing; every function here is plain and tested in ReaderRulesTest.
 *
 * A long chapter is drawn a part at a time, so its full height is never known. Its length is
 * counted in characters instead, which gives nearly the same percent as the website's height, and
 * a place saved on one opens at the same words on the other.
 */
package tech.ghemotoc.ui.reader

import kotlin.math.ceil
import tech.ghemotoc.core.api.ChapterAnswer

/** The whole chapter. */
const val FULLY_READ = 100

/** Places nearer than this to either end aren't worth an offer to go back. */
private val worthOffering = 3.0..97.0

/** What a picture, a card or a scene break counts for, in characters. */
private const val CHARACTERS_WITHOUT_WORDS = 120

/** What each part of a chapter weighs in its length. */
class ChapterLength(parts: List<ChapterPart>) {
    private val weights = parts.map { weightOf(it).coerceAtLeast(1) }
    private val total = weights.sum().coerceAtLeast(1)

    /**
     * How much is read when the screen's lower edge is inside a part.
     *
     * @param lastVisible the last part on screen, from 0; -1 before the first.
     * @param shownShare how much of that part is above the lower edge, 0 to 1.
     * @return 0 to 100.
     */
    fun percentAt(lastVisible: Int, shownShare: Float): Double {
        if (lastVisible < 0 || weights.isEmpty()) return 0.0
        if (lastVisible >= weights.size) return FULLY_READ.toDouble()
        val before = weights.take(lastVisible).sum()
        return (before + weights[lastVisible] * shownShare.coerceIn(0f, 1f)) * FULLY_READ.toDouble() / total
    }

    /** The part that holds the words at [percent]. */
    fun partAt(percent: Double): Int {
        val wanted = percent / FULLY_READ * total
        var passed = 0
        weights.forEachIndexed { index, weight ->
            passed += weight
            if (passed >= wanted) return index
        }
        return (weights.size - 1).coerceAtLeast(0)
    }

    /** How much of the part at [percent] is read there, 0 to 1: the other way round of [percentAt]. */
    fun shareAt(percent: Double): Float {
        if (weights.isEmpty()) return 0f
        val part = partAt(percent)
        val inside = percent / FULLY_READ * total - weights.take(part).sum()
        return (inside / weights[part]).toFloat().coerceIn(0f, 1f)
    }
}

/** The characters in a part. */
private fun weightOf(part: ChapterPart): Int = when (part) {
    is ChapterPart.Paragraph -> part.runs.plainText.length
    is ChapterPart.Heading -> part.runs.plainText.length
    is ChapterPart.Quote -> part.parts.sumOf { weightOf(it) }
    is ChapterPart.ItemList -> part.items.sumOf { item -> item.sumOf { weightOf(it) } }
    is LayoutRow -> part.words.length
    ChapterPart.SceneBreak, is ChapterPart.Picture, is ChapterPart.Card -> CHARACTERS_WITHOUT_WORDS
}

/** Words a reader gets through in a minute, as get_chapter() and the website count them (chapterEndLine.ts). */
private const val WORDS_PER_MINUTE = 200.0

/** The minutes a chapter of [words] words takes, at least 1. */
fun minutesForWords(words: Int): Int = ceil(words / WORDS_PER_MINUTE).toInt().coerceAtLeast(1)

/** The minutes left at [percent], at least 1; null once the chapter is read. */
fun minutesLeft(minutesToRead: Int, percent: Double): Int? {
    if (percent >= FULLY_READ) return null
    return ceil(minutesToRead * (FULLY_READ - percent) / FULLY_READ).toInt().coerceAtLeast(1)
}

/** Whether to offer going back to a saved place: not at the very start or the very end. */
fun isWorthGoingBackTo(percent: Double): Boolean = percent in worthOffering

/** What get_chapter() says where the law asks for an age check, which needs an account. */
const val AGE_CHECK_GATE = "check_log_in"

/** What stands between the reader and a chapter's text. */
enum class ReaderDoor {
    /** The question in front of a work for adults. */
    GATE,

    /** A visitor has to log in or join before the text opens (S1-E10-15). */
    LOG_IN,

    /** No text came, and nothing the reader can answer would bring it. */
    NO_TEXT,

    /** The text, or the first part of it. */
    OPEN,
}

/** Which of them this chapter has; the database decided, the app only reads it. */
fun doorOf(chapter: ChapterAnswer): ReaderDoor = when {
    chapter.adultGate == "log_in" || chapter.adultGate == AGE_CHECK_GATE -> ReaderDoor.LOG_IN
    chapter.matureGate != null || chapter.needsAdultAnswer == true -> ReaderDoor.GATE
    // A recipe can be all fields and no running text.
    chapter.body.isNullOrBlank() && chapter.layoutFields == null -> ReaderDoor.NO_TEXT
    else -> ReaderDoor.OPEN
}
