/*
 * A chapter's blocks and the "spot" a shared link points to (APPS-2d port of
 * src/lib/chapter-blocks.ts; story S1-E4-11).
 *
 * A block is a run of text between blank lines in the chapter's stored Markdown, counted from 1;
 * a line with only spaces or tabs counts as blank, and empty runs are left out. The database cuts
 * the same way (chapter_blocks()), so block 3 means the same paragraph in the app's reader, on
 * the website and in the link preview.
 * A spot is the end of a shared address: "p3" for block 3, "p3-5" for blocks 3 to 5, at most
 * five blocks: /s/<story>/<chapter>/p3-5.
 * Who calls it: the reader and share screens in :shared:ui. Offsets count UTF-16 code units, as
 * both Kotlin and JavaScript index strings.
 * contracts/rule-cases/chapter-blocks.json holds the cases the website and this file both pass.
 */
package tech.ghemotoc.core.rules

/** The most blocks one shared passage may hold (get_shared_passage() refuses more). */
const val MAXIMUM_SHARED_BLOCKS: Int = 5

/**
 * One block of a chapter.
 *
 * @property number its number, from 1.
 * @property start where its text starts in the Markdown (line breaks at its ends skipped).
 * @property text its text, with line breaks at either end trimmed (as the database keeps it).
 */
data class ChapterBlock(val number: Int, val start: Int, val text: String)

/** The blocks a spot covers, first and last included. */
data class SpotRange(val first: Int, val last: Int)

/** A blank line: a line break, then only spaces or tabs, then another line break. */
private val blankLinePattern = Regex("\n[ \t]*\n")

/** A spot: p, a block number, and maybe a dash and a last block number (ASCII digits only). */
private val spotPattern = Regex("^p([1-9][0-9]{0,4})(?:-([1-9][0-9]{0,4}))?$")

/** Keeps one run of text as a block when it has any words, with its line breaks trimmed. */
private fun addBlock(blocks: MutableList<ChapterBlock>, markdown: String, from: Int, to: Int) {
    val part = markdown.substring(from, to)
    // Empty runs, or runs of only spaces, tabs and line breaks, aren't blocks (as btrim() in SQL).
    if (part.all { character -> character == ' ' || character == '\t' || character == '\n' }) return
    val leadingBreaks = part.length - part.trimStart('\n').length
    blocks.add(ChapterBlock(blocks.size + 1, from + leadingBreaks, part.trim('\n')))
}

/**
 * Cuts a chapter into its blocks.
 *
 * @param markdown the chapter as stored.
 * @return the blocks, in order.
 */
fun chapterBlocks(markdown: String): List<ChapterBlock> {
    val blocks = mutableListOf<ChapterBlock>()
    var runStart = 0
    // Each blank line ends one run and starts the next, as regexp_split_to_table() does.
    for (blankLine in blankLinePattern.findAll(markdown)) {
        addBlock(blocks, markdown, runStart, blankLine.range.first)
        runStart = blankLine.range.last + 1
    }
    addBlock(blocks, markdown, runStart, markdown.length)
    return blocks
}

/**
 * Which block a place in the Markdown belongs to.
 *
 * @param blocks chapterBlocks()'s answer.
 * @param offset a place in the Markdown, such as where a drawn paragraph starts.
 * @return the number of the last block starting at or before it (1 before the first).
 */
fun blockNumberAt(blocks: List<ChapterBlock>, offset: Int): Int {
    var found = 1
    for (block in blocks) {
        if (block.start > offset) break
        found = block.number
    }
    return found
}

/**
 * Reads the spot at the end of a shared address.
 *
 * @param spot "p3" or "p3-5" (anything else is not a spot).
 * @return the blocks it covers, or null when it isn't a spot or covers more than five blocks.
 */
fun parseSpot(spot: String?): SpotRange? {
    val match = spotPattern.find(spot ?: "") ?: return null
    val first = match.groupValues[1].toInt()
    val lastText = match.groupValues[2]
    val last = if (lastText.isEmpty()) first else lastText.toInt()
    if (last < first || last - first >= MAXIMUM_SHARED_BLOCKS) return null
    return SpotRange(first, last)
}

/** Writes a spot for an address: "p3" for one block, "p3-5" for several. */
fun spotFor(range: SpotRange): String =
    if (range.first == range.last) "p${range.first}" else "p${range.first}-${range.last}"
