/*
 * The contents of a classic we only partly have, with the missing parts in their place (S1-E16-39;
 * board B21; Kotlin port of the website's src/features/reading/lib/missingParts.ts: change that
 * file first).
 * Who calls it: PartsList draws the entries; StoryPageRepository reads MissingPart.
 * What it calls next: nothing; every function here is plain and tested in MissingPartsTest.
 */
package tech.ghemotoc.ui.story

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

/** How many missing parts in a row fold into one row. */
private const val FOLD_FROM = 3

/** How many parts a story's page adds at a time. */
const val PARTS_PER_LOAD = 60

/** A part the library doesn't have. @property afterPosition the chapter it follows; 0 = before the first. */
@Serializable
data class MissingPart(@SerialName("after_position") val afterPosition: Int, val title: String)

/** One row of the contents. */
sealed interface ContentsEntry {
    /** The number of its first part in the whole work. */
    val partNumber: Int

    /** How many parts the row stands for. */
    val partCount: Int get() = 1

    /** A chapter to read; its number is its place in the whole work. */
    data class Part(val row: ChapterListRow.One, override val partNumber: Int) : ContentsEntry

    /** One part that isn't in the library. */
    data class Missing(val title: String, override val partNumber: Int) : ContentsEntry

    /** Three or more missing parts in a row, folded. */
    data class Run(val titles: List<String>, override val partNumber: Int) : ContentsEntry {
        override val partCount: Int get() = titles.size

        /** The number of its last part. */
        val lastNumber: Int get() = partNumber + titles.size - 1
    }
}

/**
 * Every row, in the work's order.
 *
 * @param openRuns the first part numbers of the runs the reader opened.
 */
fun contentsEntries(rows: List<ChapterListRow.One>, missing: List<MissingPart>, openRuns: Set<Int> = emptySet()): List<ContentsEntry> {
    val byPlace = missing.groupBy({ it.afterPosition }, { it.title })
    val entries = mutableListOf<ContentsEntry>()
    var partNumber = 1
    // Adds the missing parts that follow a place, and counts them.
    fun addMissing(position: Int) {
        val titles = byPlace[position].orEmpty()
        entries += runEntries(titles, partNumber, isOpen = partNumber in openRuns)
        partNumber += titles.size
    }
    // Step 1: the parts before the first chapter.
    addMissing(position = 0)
    // Step 2: each chapter with its number in the whole work, then the parts after it.
    rows.forEach { row ->
        entries += ContentsEntry.Part(row.copy(chapter = row.chapter.copy(kindNumber = partNumber)), partNumber)
        partNumber += 1
        addMissing(row.chapter.number)
    }
    return entries
}

/** One row for a long run, or a row for each part of a short or opened one. */
private fun runEntries(titles: List<String>, firstNumber: Int, isOpen: Boolean): List<ContentsEntry> {
    if (titles.size >= FOLD_FROM && !isOpen) return listOf(ContentsEntry.Run(titles, firstNumber))
    return titles.mapIndexed { index, title -> ContentsEntry.Missing(title, firstNumber + index) }
}

/** The rows of the first [limit] parts; a folded run that crosses the limit is cut there. */
fun firstParts(entries: List<ContentsEntry>, limit: Int): List<ContentsEntry> {
    val shown = mutableListOf<ContentsEntry>()
    entries.forEach { entry ->
        val room = limit - shown.sumOfParts()
        when {
            room <= 0 -> return shown
            entry is ContentsEntry.Run && entry.partCount > room -> shown += runEntries(entry.titles.take(room), entry.partNumber, isOpen = false)
            else -> shown += entry
        }
    }
    return shown
}

/** How many parts the rows stand for. */
fun List<ContentsEntry>.sumOfParts(): Int = sumOf { it.partCount }
