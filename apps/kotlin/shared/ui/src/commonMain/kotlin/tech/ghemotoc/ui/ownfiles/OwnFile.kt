/*
 * What stands in a file of a writer's own work, whatever its format (S1-E16-41; the website's
 * src/lib/word/wordTypes.ts). Word and PDF draw the same OwnFile, so both always say the same.
 * Who makes it: StoryFile.kt, PlanFile.kt and AtlasFile.kt.
 * Who reads it: WordFile.kt and OwnPdf.kt.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookRun

/** One line such as "Created: 17 October 2026". */
data class OwnDetail(val label: String, val value: String)

/**
 * One part of the file, which starts on a new page.
 *
 * @property facts a line in italics under the heading ("Status: Draft · Created: …"), or null.
 */
data class OwnPart(val heading: String, val facts: String?, val blocks: List<BookBlock>)

/**
 * The whole file.
 *
 * @property byLine "By Ana Lind".
 * @property languageCode the language of the writer's words, for spelling and screen readers.
 * @property changedAt when the work last changed, as an ISO date and time.
 * @property note one line in place of the parts, when there is nothing to put in them.
 */
data class OwnFile(
    val title: String,
    val writerName: String,
    val byLine: String,
    val details: List<OwnDetail>,
    val languageCode: String,
    val changedAt: String,
    val parts: List<OwnPart>,
    val note: String? = null,
) {
    /** Every picture the text shows, once each. */
    val pictureIds: Set<String> get() = parts.flatMap { it.blocks }.flatMap(::picturesIn).toSet()
}

private fun picturesIn(block: BookBlock): List<String> = when (block) {
    is BookBlock.Picture -> listOf(block.pictureId)
    is BookBlock.Quote -> block.blocks.flatMap(::picturesIn)
    is BookBlock.ItemList -> block.items.flatten().flatMap(::picturesIn)
    else -> emptyList()
}

/** "Role: Lead", the label in bold. */
internal val OwnDetail.asLine: BookBlock.Line
    get() = BookBlock.Line(listOf(BookRun("$label: ", isBold = true), BookRun(value)))

/** The lines that have a value; an empty field prints nothing. */
internal fun filled(vararg details: Pair<String, String?>): List<OwnDetail> =
    details.mapNotNull { (label, value) -> value?.trim()?.takeIf { it.isNotEmpty() }?.let { OwnDetail(label, it) } }
