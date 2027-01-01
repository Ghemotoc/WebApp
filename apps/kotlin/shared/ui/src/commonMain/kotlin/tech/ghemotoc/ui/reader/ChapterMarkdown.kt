/*
 * Reads a chapter's stored Markdown into parts the reader draws (APPS-HUB-3; Kotlin port of the
 * reading half of the website's src/features/writing/lib/chapterMarkdown.ts).
 * Who calls it: ReaderContent, once for each chapter.
 * What it calls next: InlineMarkdown.kt for the words inside a block.
 *
 * The subset is the editor's: paragraphs, headings, quotes, lists, scene breaks, pictures, cards
 * and footnotes. Anything else (code, tables, raw HTML) keeps its words and loses its look, so a
 * chapter can never bring a script or a strange layout into the app (CLAUDE.md rule 8).
 */
package tech.ghemotoc.ui.reader

private val headingLine = Regex("^ {0,3}(#{1,6})(?:[ \\t]+(.*?))?(?:[ \\t]+#+)?[ \\t]*$")
private val sceneBreakLine = Regex("^ {0,3}([*_-])(?:[ \\t]*\\1){2,}[ \\t]*$")
private val underline = Regex("^ {0,3}(=+|-+)[ \\t]*$")
private val quoteMark = Regex("^ {0,3}> ?")
private val listMark = Regex("^( {0,3})([-+*]|[0-9]{1,9}[.)])( +|$)")
private val fenceLine = Regex("^ {0,3}(```+|~~~+).*$")
private const val ID = "([0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})"
private val mediaLine = Regex("""^!\[(.*)]\((picture|embed):$ID\)$""", RegexOption.IGNORE_CASE)

/** The deepest a quote or a list can sit inside another; more is drawn at this depth. */
private const val DEEPEST = 8

/**
 * Reads a chapter.
 *
 * @param markdown the text as stored.
 * @return its parts, in reading order; an empty chapter has none.
 */
fun chapterParts(markdown: String): List<ChapterPart> =
    BlockReader(FootnoteCounter()).read(markdown.replace("\r\n", "\n").split('\n'), depth = 0)

/** The line each of chapterParts()'s parts starts on, from 0, so that a note finds its paragraph. */
fun partStartLines(markdown: String): List<Int> {
    val starts = mutableListOf<Int>()
    BlockReader(FootnoteCounter(), starts::add).read(markdown.split('\n'), depth = 0)
    return starts
}

/** Whether a line has no words; a poem's non-breaking spaces count as words, as in CommonMark. */
private fun String.isBlankLine(): Boolean = all { it == ' ' || it == '\t' }

/** Without the spaces and tabs in front; non-breaking spaces stay, because they indent a poem. */
private fun String.withoutIndent(): String = trimStart(' ', '\t')

/** Whether a line starts a block of its own, which ends the paragraph before it. */
private fun String.endsParagraph(): Boolean {
    if (isBlankLine() || headingLine.matches(this) || sceneBreakLine.matches(this)) return true
    if (quoteMark.containsMatchIn(this) || fenceLine.matches(this)) return true
    // Only a list that starts at 1 and has words can interrupt a paragraph: "1987. A good year" can't.
    val mark = listMark.find(this) ?: return false
    val isFirst = mark.groupValues[2].length == 1 || mark.groupValues[2].dropLast(1) == "1"
    return isFirst && !substring(mark.range.last + 1).isBlankLine()
}

/** Reads blocks line by line. @param onPart told the line each part of the chapter itself starts on. */
private class BlockReader(private val footnotes: FootnoteCounter, private val onPart: (Int) -> Unit = {}) {
    /** Reads [lines]; a quote or a list item comes back here with its own lines. */
    fun read(lines: List<String>, depth: Int): List<ChapterPart> {
        val parts = mutableListOf<ChapterPart>()
        var at = 0
        while (at < lines.size) {
            val line = lines[at]
            val start = at
            val partsBefore = parts.size
            at = when {
                line.isBlankLine() -> at + 1
                sceneBreakLine.matches(line) -> {
                    parts.add(ChapterPart.SceneBreak)
                    at + 1
                }
                headingLine.matches(line) -> {
                    parts.add(heading(line))
                    at + 1
                }
                fenceLine.matches(line) -> readFence(lines, at, parts)
                depth < DEEPEST && quoteMark.containsMatchIn(line) -> readQuote(lines, at, depth, parts)
                depth < DEEPEST && listMark.containsMatchIn(line) -> readList(lines, at, depth, parts)
                else -> readParagraph(lines, at, parts)
            }
            if (depth == 0 && parts.size > partsBefore) onPart(start)
        }
        return parts
    }

    /** "## Two"; levels snap to 2 and 3, because 1 is the story's title and 4 is too small. */
    private fun heading(line: String): ChapterPart {
        val match = headingLine.matchEntire(line)!!
        val level = if (match.groupValues[1].length <= 2) 2 else 3
        return ChapterPart.Heading(level, inlineRuns(match.groupValues[2], footnotes))
    }

    /** Text between two fences becomes an ordinary paragraph. */
    private fun readFence(lines: List<String>, start: Int, parts: MutableList<ChapterPart>): Int {
        var end = start + 1
        while (end < lines.size && !fenceLine.matches(lines[end])) end++
        val text = lines.subList(start + 1, end).joinToString("\n")
        if (text.isNotBlank()) parts.add(ChapterPart.Paragraph(listOf(TextRun.Words(text))))
        return end + 1
    }

    /** Lines with ">" in front, and the lines that carry on their last paragraph without it. */
    private fun readQuote(lines: List<String>, start: Int, depth: Int, parts: MutableList<ChapterPart>): Int {
        val inside = mutableListOf<String>()
        var at = start
        while (at < lines.size) {
            val line = lines[at]
            val mark = quoteMark.find(line)
            val carriesOn = !line.endsParagraph() && inside.lastOrNull()?.isBlankLine() == false
            if (mark == null && !carriesOn) break
            inside.add(if (mark == null) line else line.substring(mark.range.last + 1))
            at++
        }
        parts.add(ChapterPart.Quote(read(inside, depth + 1)))
        return at
    }

    /** Neighbouring items with the same kind of mark. */
    private fun readList(lines: List<String>, start: Int, depth: Int, parts: MutableList<ChapterPart>): Int {
        val firstMark = listMark.find(lines[start])!!.groupValues[2]
        val items = mutableListOf<List<ChapterPart>>()
        var at = start
        while (at < lines.size) {
            val mark = listMark.find(lines[at])
            val isSameList = mark != null && mark.groupValues[2].last() == firstMark.last() && !sceneBreakLine.matches(lines[at])
            if (!isSameList) break
            val item = itemLines(lines, at, mark)
            items.add(read(item.lines, depth + 1))
            at = item.next
        }
        parts.add(ChapterPart.ItemList(firstMark.dropLast(1).toIntOrNull(), items))
        return at
    }

    /** An item's own lines without their indent, and where the next line after them is. */
    private class ItemLines(val lines: List<String>, val next: Int)

    /** Collects the item that starts at [start]. */
    private fun itemLines(lines: List<String>, start: Int, mark: MatchResult): ItemLines {
        // More than four spaces after the mark belong to the text, as in CommonMark.
        val gap = mark.groupValues[3].length.let { if (it in 1..4) it else 1 }
        val indent = mark.groupValues[1].length + mark.groupValues[2].length + gap
        val inside = mutableListOf(lines[start].drop(indent))
        var at = start + 1
        while (at < lines.size) {
            val line = lines[at]
            val isIndented = line.length > indent && line.take(indent).isBlankLine()
            // Any item mark starts the next item here, whatever its number.
            val carriesOn = !line.endsParagraph() && !listMark.containsMatchIn(line) && !inside.last().isBlankLine()
            when {
                line.isBlankLine() -> inside.add("")
                isIndented -> inside.add(line.drop(indent))
                carriesOn -> inside.add(line)
                else -> break
            }
            at++
        }
        return ItemLines(inside, at)
    }

    /** Lines up to the next blank one or the next block. */
    private fun readParagraph(lines: List<String>, start: Int, parts: MutableList<ChapterPart>): Int {
        val inside = mutableListOf(lines[start].withoutIndent())
        var at = start + 1
        while (at < lines.size) {
            // Text underlined with === or --- is a heading.
            if (underline.matches(lines[at])) {
                parts.add(ChapterPart.Heading(2, inlineRuns(inside.joinToString("\n").trimEnd(' ', '\t'), footnotes)))
                return at + 1
            }
            if (lines[at].endsParagraph()) break
            inside.add(lines[at].withoutIndent())
            at++
        }
        val text = inside.joinToString("\n").trimEnd(' ', '\t')
        parts.add(media(text) ?: ChapterPart.Paragraph(inlineRuns(text, footnotes)))
        return at
    }

    /** A picture or a card stands alone in its paragraph; null for ordinary text. */
    private fun media(text: String): ChapterPart? {
        val match = mediaLine.matchEntire(text) ?: return null
        val words = inlineRuns(match.groupValues[1], FootnoteCounter()).plainText
        val id = match.groupValues[3].lowercase()
        return if (match.groupValues[2].lowercase() == "picture") ChapterPart.Picture(id, words) else ChapterPart.Card(id, words)
    }
}
