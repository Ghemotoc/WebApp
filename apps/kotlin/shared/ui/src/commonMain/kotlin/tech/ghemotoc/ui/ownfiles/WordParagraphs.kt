/*
 * Turns the pieces of a text into Word's paragraphs (S1-E16-41; the website's
 * src/lib/word/chapterTextToWord.ts and layoutsToWord.ts, with the same measures).
 * Who calls it: WordFile.kt.
 * What it calls next: WordParts.kt for a picture's drawing.
 */
package tech.ghemotoc.ui.ownfiles

import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookPicture
import tech.ghemotoc.ui.bookfile.BookPoemLine
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.escapeXml

/** Word measures in twentieths of a point: 720 is half an inch. */
private const val HALF_INCH = 720
private const val HANGING = 360

/** A play's names stand in a column of their own, an inch and a half wide. */
private const val NAME_COLUMN = 2160

/** The space after a stanza, and after a speech or a direction. */
private const val STANZA_GAP = 240
private const val SPEECH_GAP = 120

/** The name of a song's part: its size in half points, and the space under it. */
private const val PART_NAME_SIZE = 20
private const val PART_NAME_GAP = 40

/** Lists have two levels, as in the editor. */
private const val DEEPEST_LEVEL = 1

/** The list of dots in numbering.xml; every numbered list gets the next number. */
private const val DOTS = 1

/**
 * How a paragraph looks.
 *
 * @property style the name of a style in styles.xml, or null for ordinary text.
 * @property list the list it is an item of, with its level; null for none.
 * @property hasTab puts a tab stop at [left], after a play's name.
 * @property left how far in its lines stand, and [hanging] how much less the first one does.
 * @property right how far in its lines end.
 * @property before the space above it.
 * @property after the space under it; null leaves it to the style.
 * @property isAtEnd puts its lines at the far side.
 * @property staysWithNext keeps it on the page of the paragraph after it.
 * @property letters how its words are drawn; null leaves it to the style.
 */
internal data class WordLook(
    val style: String? = null,
    val startsPage: Boolean = false,
    val list: Pair<Int, Int>? = null,
    val hasTab: Boolean = false,
    val left: Int = 0,
    val hanging: Int = 0,
    val right: Int = 0,
    val before: Int = 0,
    val after: Int? = null,
    val isCentred: Boolean = false,
    val isAtEnd: Boolean = false,
    val staysWithNext: Boolean = false,
    val letters: WordLetters? = null,
)

/**
 * Letters that differ from the style's.
 *
 * @property font the name of a font that Word has, or null for the style's.
 * @property size in half points.
 * @property isInCapitals draws capitals and keeps the words as they were typed.
 */
internal data class WordLetters(val font: String? = null, val size: Int, val isInCapitals: Boolean = false)

/**
 * Writes paragraphs and remembers what the other parts of the file need to know about them.
 *
 * @param pictures the pictures that arrived, by their ID.
 */
internal class WordParagraphs(private val pictures: Map<String, BookPicture>, private val isRightToLeft: Boolean) {
    /** The words of every footnote; Word numbers them through the whole file. */
    val footnotes = mutableListOf<String>()

    /** Every address once; the link in the text names its place here. */
    val links = mutableListOf<String>()

    /** The pictures the text shows, in reading order. */
    val usedPictures = mutableListOf<BookPicture>()

    /** The first number of each numbered list. */
    val numberedLists = mutableListOf<Int>()

    /** The footnotes of the text being written, by the numbers its runs have. */
    private var notesOfText: List<String> = emptyList()

    /** The paragraphs of [blocks], one after another. */
    fun of(blocks: List<BookBlock>): String = buildString {
        blocks.forEachIndexed { index, block ->
            // A text's footnotes stand after it; a part may hold several texts.
            val notes = blocks.asSequence().drop(index).firstNotNullOfOrNull { it as? BookBlock.Notes }
            notesOfText = notes?.notes.orEmpty()
            append(paragraphsOf(block, WordLook()))
        }
    }

    /** One paragraph. */
    fun paragraph(runs: List<BookRun>, look: WordLook = WordLook()): String =
        "<w:p>${propertiesOf(look)}${runs.joinToString("") { runOf(it, look.letters) }}</w:p>"

    /** @param inside the look of what the block stands in: a quotation or an item of a list. */
    private fun paragraphsOf(block: BookBlock, inside: WordLook): String = when (block) {
        is BookBlock.Paragraph -> paragraph(block.runs, inside)
        is BookBlock.Line -> paragraph(block.runs, inside)
        is BookBlock.Heading -> paragraph(block.runs, WordLook("Heading${block.level}", isCentred = block.isCentred))
        is BookBlock.Face -> paragraph(listOf(BookRun(block.name)), WordLook("Heading2"))
        BookBlock.SceneBreak -> paragraph(listOf(BookRun("* * *")), WordLook(isCentred = true))
        is BookBlock.Quote -> {
            val look = inside.copy(style = "Quote", left = inside.left + HALF_INCH)
            block.blocks.joinToString("") { paragraphsOf(it, look) }
        }
        is BookBlock.ItemList -> list(block, level = 0)
        is BookBlock.Stanza -> stanza(block)
        is BookBlock.Speech -> named(block.name.uppercase(), block.runs)
        // The word of a sound stands as the writer typed it, so nobody takes it for a speaker.
        is BookBlock.Sound -> named(block.word, block.runs)
        is BookBlock.ScriptLine -> paragraph(block.runs, scriptLook(block.kind))
        is BookBlock.Direction -> direction(block)
        is BookBlock.Picture -> picture(block)
        // Word puts the footnotes at the foot of their pages.
        is BookBlock.Notes -> ""
    }

    /** A list; each item's first paragraph carries its dot or its number. */
    private fun list(block: BookBlock.ItemList, level: Int): String {
        val number = if (block.firstNumber == null) {
            DOTS
        } else {
            numberedLists += block.firstNumber
            DOTS + numberedLists.size
        }
        val left = HALF_INCH * (level + 1)
        val marked = WordLook(list = number to level, left = left, hanging = HANGING)
        return block.items.joinToString("") { item ->
            item.mapIndexed { index, piece ->
                when {
                    piece is BookBlock.ItemList -> list(piece, minOf(level + 1, DEEPEST_LEVEL))
                    index == 0 -> paragraphsOf(piece, marked)
                    else -> paragraphsOf(piece, WordLook(left = left))
                }
            }.joinToString("")
        }
    }

    /** The name of a song's part, then the lines one by one. */
    private fun stanza(block: BookBlock.Stanza): String {
        val look = WordLook(
            after = PART_NAME_GAP,
            isCentred = block.isCentred,
            staysWithNext = true,
            letters = WordLetters(size = PART_NAME_SIZE),
        )
        val name = block.name?.let { paragraph(listOf(BookRun(it, isBold = true)), look) }.orEmpty()
        val lines = block.lines.mapIndexed { index, line ->
            poemLine(line, block.isCentred, isLast = index == block.lines.lastIndex)
        }
        return name + lines.joinToString("")
    }

    /** One line of a poem; a long one wraps under itself. */
    private fun poemLine(line: BookPoemLine, isCentred: Boolean, isLast: Boolean): String {
        val look = WordLook(after = if (isLast) STANZA_GAP else 0, isCentred = isCentred, staysWithNext = !isLast)
        val indent = line.indentSteps * HALF_INCH + HANGING
        return paragraph(line.runs, if (isCentred) look else look.copy(left = indent, hanging = HANGING))
    }

    /** A name or a sound's word in its column, then what belongs to it. */
    private fun named(name: String, runs: List<BookRun>): String {
        val look = WordLook(hasTab = true, left = NAME_COLUMN, hanging = NAME_COLUMN, after = SPEECH_GAP)
        return paragraph(listOf(BookRun("$name\t", isBold = true)) + runs, look)
    }

    private fun direction(block: BookBlock.Direction): String {
        val look = WordLook(left = if (block.isCentred) 0 else NAME_COLUMN, after = SPEECH_GAP, isCentred = block.isCentred)
        return paragraph(block.runs.map { it.copy(isItalic = true) }, look)
    }

    /** The picture with its description for screen readers, or the line that stands in for it. */
    private fun picture(block: BookBlock.Picture): String {
        val picture = pictures[block.pictureId]
            ?: return paragraph(listOf(BookRun(block.missingLine, isItalic = true)))
        usedPictures += picture
        val drawing = wordPicture(picture, number = usedPictures.size, description = block.description)
        return "<w:p>${propertiesOf(WordLook(isCentred = true))}<w:r>$drawing</w:r></w:p>"
    }

    /** What stands before a paragraph's words. Word opens a file only when these stand in this order. */
    private fun propertiesOf(look: WordLook): String {
        val properties = listOfNotNull(
            look.style?.let { """<w:pStyle w:val="$it"/>""" },
            "<w:keepNext/>".takeIf { look.staysWithNext },
            "<w:pageBreakBefore/>".takeIf { look.startsPage },
            look.list?.let { (number, level) -> """<w:numPr><w:ilvl w:val="$level"/><w:numId w:val="$number"/></w:numPr>""" },
            """<w:tabs><w:tab w:val="left" w:pos="${look.left}"/></w:tabs>""".takeIf { look.hasTab },
            "<w:bidi/>".takeIf { isRightToLeft },
            look.after?.let { """<w:spacing w:before="${look.before}" w:after="$it"/>""" },
            indentOf(look).takeIf { look.left > 0 },
            """<w:jc w:val="center"/>""".takeIf { look.isCentred },
            // Word's "right" is the far side, also in a text that runs from right to left.
            """<w:jc w:val="right"/>""".takeIf { look.isAtEnd },
        )
        return if (properties.isEmpty()) "" else properties.joinToString("", "<w:pPr>", "</w:pPr>")
    }

    private fun indentOf(look: WordLook): String {
        val right = if (look.right > 0) """ w:right="${look.right}"""" else ""
        return """<w:ind w:left="${look.left}"$right w:hanging="${look.hanging}"/>"""
    }

    /** Words in one look, a link or a footnote's number. */
    private fun runOf(run: BookRun, letters: WordLetters?): String {
        if (run.noteNumber != null) return footnote(run.noteNumber)
        val words = "<w:r>${looksOf(run, letters)}${wordText(run.text)}</w:r>"
        if (run.link == null) return words
        if (run.link !in links) links += run.link
        return """<w:hyperlink r:id="link${links.indexOf(run.link) + 1}" w:history="1">$words</w:hyperlink>"""
    }

    /** How a run looks. Word opens a file only when these stand in this order too. */
    private fun looksOf(run: BookRun, letters: WordLetters?): String {
        val looks = listOfNotNull(
            """<w:rStyle w:val="Hyperlink"/>""".takeIf { run.link != null },
            letters?.font?.let { """<w:rFonts w:ascii="$it" w:hAnsi="$it" w:eastAsia="$it" w:cs="$it"/>""" },
            "<w:b/><w:bCs/>".takeIf { run.isBold },
            "<w:i/><w:iCs/>".takeIf { run.isItalic },
            "<w:caps/>".takeIf { letters?.isInCapitals == true },
            letters?.size?.let { """<w:sz w:val="$it"/><w:szCs w:val="$it"/>""" },
            "<w:rtl/>".takeIf { isRightToLeft },
        )
        return if (looks.isEmpty()) "" else looks.joinToString("", "<w:rPr>", "</w:rPr>")
    }

    private fun footnote(numberInText: Int): String {
        footnotes += notesOfText.getOrElse(numberInText - 1) { "" }
        return """<w:r><w:rPr><w:rStyle w:val="FootnoteReference"/></w:rPr><w:footnoteReference w:id="${footnotes.size}"/></w:r>"""
    }
}

/** Words as Word keeps them: new lines and tabs are marks of their own. */
internal fun wordText(text: String): String {
    val parts = Regex("[\n\t]|[^\n\t]+").findAll(text.filter { it >= ' ' || it == '\n' || it == '\t' })
    return parts.joinToString("") { part ->
        when (part.value) {
            "\n" -> "<w:br/>"
            "\t" -> "<w:tab/>"
            else -> """<w:t xml:space="preserve">${escapeXml(part.value)}</w:t>"""
        }
    }
}
