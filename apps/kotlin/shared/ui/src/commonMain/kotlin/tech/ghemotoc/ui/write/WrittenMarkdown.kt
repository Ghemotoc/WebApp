/*
 * Turns the editor's text into the Markdown a chapter is stored in (S1-E16-13; the writing half of
 * the website's src/features/writing/lib/chapterMarkdown.ts).
 * Who calls it: ChapterParagraphs.kt, for each change of the text.
 * What it calls next: nothing.
 *
 * contracts/rule-cases/chapter-writing.json holds chapters that must come back unchanged, here and
 * on the website, so a chapter can go from one to the other without losing anything.
 */
package tech.ghemotoc.ui.write

/** A line break inside a paragraph. */
private const val LINE_BREAK = "  \n"

/** Characters that would start a look or a link if they stood alone. */
private const val SPECIAL = "\\*_`[]<>~"

/** A line start Markdown reads as a heading, a quote or a bullet. */
private val markAtStart = Regex("^[#>+-]+(?=\\s|$)")

/** A line start Markdown reads as a numbered list. */
private val numberAtStart = Regex("^([0-9]+)([.)])(?=\\s|$)")

/** A line of only these underlines the line above it, which would make a heading. */
private val underline = Regex("^=+\\s*$")

/** "&amp;" typed as such must not come back as "&". */
private val writtenCharacter = Regex("&(?=#?[0-9A-Za-z]+;)")

/** A space that Markdown keeps at the start of a line, for a poem's indents. */
private const val KEPT_SPACE = '\u00A0'

/**
 * The paragraphs of [text] as Markdown.
 *
 * @param isPoem a poem keeps the spaces at the start of a line; elsewhere they are dropped.
 */
internal fun markdownOf(text: EditorText, isPoem: Boolean): String =
    paragraphRanges(text.text).map { paragraphMarkdown(text, it, isPoem) }.filter { it.isNotEmpty() }.joinToString(PARAGRAPH_GAP)

/** Where each paragraph is, without the empty lines between them. */
internal fun paragraphRanges(text: String): List<IntRange> {
    val ranges = mutableListOf<IntRange>()
    var start = 0
    while (start <= text.length) {
        val gap = text.indexOf(PARAGRAPH_GAP, start)
        val end = if (gap < 0) text.length else gap
        if (end > start) ranges.add(start until end)
        start = if (gap < 0) text.length + 1 else gap + PARAGRAPH_GAP.length
    }
    return ranges
}

/** One paragraph with the mark of its kind in front. */
private fun paragraphMarkdown(text: EditorText, range: IntRange, isPoem: Boolean): String {
    val words = text.text.substring(range)
    if (words.trim() == SCENE_BREAK) return SCENE_BREAK
    val lines = linesIn(text.text, range).map { lineMarkdown(text, it, isPoem) }.filter { it.isNotEmpty() }
    if (lines.isEmpty()) return ""
    return when (text.looks[range.first].kind) {
        ParagraphKind.Body -> lines.joinToString(LINE_BREAK)
        // A heading is one line in Markdown, so its line breaks become spaces.
        ParagraphKind.Heading -> "## " + lines.joinToString(" ")
        ParagraphKind.SmallHeading -> "### " + lines.joinToString(" ")
        ParagraphKind.Quote -> lines.joinToString(LINE_BREAK) { "> $it" }
    }
}

/** Where each line of the paragraph at [range] is. */
private fun linesIn(text: String, range: IntRange): List<IntRange> {
    val lines = mutableListOf<IntRange>()
    var start = range.first
    for (index in range) {
        if (text[index] != '\n') continue
        lines.add(start until index)
        start = index + 1
    }
    lines.add(start..range.last)
    return lines
}

/** One line: its runs with their marks. */
private fun lineMarkdown(text: EditorText, line: IntRange, isPoem: Boolean): String {
    val words = line.filter { text.text[it] != '\n' }
    val first = words.firstOrNull { !text.text[it].isPlainSpace() } ?: return ""
    val last = words.last { !text.text[it].isPlainSpace() }
    val indent = if (isPoem) KEPT_SPACE.toString().repeat(first - line.first) else ""
    val shown = first..last
    val looks = writableLooks(text, shown)
    val written = StringBuilder(indent)
    val startsWithWords = indent.isEmpty()
    for (piece in runsOf(looks) { before, after -> before.link == after.link }) {
        val words = text.text.substring(first + piece.first, first + piece.last + 1)
        written.appendPiece(words, looks.slice(piece), startsLine = piece.first == 0 && startsWithWords)
    }
    return written.toString()
}

private fun Char.isPlainSpace() = this == ' ' || this == '\t'

/** Neighbouring places that [belong] together, a footnote always on its own. */
private fun runsOf(
    looks: List<CharacterLook>,
    belong: (CharacterLook, CharacterLook) -> Boolean = { before, after -> before == after },
): List<IntRange> {
    val runs = mutableListOf<IntRange>()
    var start = 0
    for (index in looks.indices) {
        val look = looks[index]
        val next = looks.getOrNull(index + 1)
        if (next != null && look.note == null && next.note == null && belong(look, next)) continue
        runs.add(start..index)
        start = index + 1
    }
    return runs
}

/**
 * The looks of a line as Markdown can write them. Bold and italic can't start or end with a space,
 * nor with a sign that touches a letter outside ("**wait,**he"). Such a character at the edge is
 * written plain: that is hardly seen, and the words between keep their look.
 */
private fun writableLooks(text: EditorText, line: IntRange): List<CharacterLook> {
    val looks = line.map { text.looks[it].copy(kind = ParagraphKind.Body) }.toMutableList()
    for (run in runsOf(looks.toList())) {
        if (!looks[run.first].isBold && !looks[run.first].isItalic) continue
        var start = run.first
        var end = run.last
        while (start <= end && !canEdge(text, line, looks, start, outside = start - 1)) looks[start] = looks[start++].plain()
        while (end >= start && !canEdge(text, line, looks, end, outside = end + 1)) looks[end] = looks[end--].plain()
    }
    return looks
}

private fun CharacterLook.plain() = copy(isBold = false, isItalic = false)

/** Whether a mark can stand between the character at [edge] and the one [outside] its run. */
private fun canEdge(text: EditorText, line: IntRange, looks: List<CharacterLook>, edge: Int, outside: Int): Boolean {
    val character = text.text[line.first + edge]
    if (character.isWhitespace()) return false
    if (character.isLetterOrDigit() || outside !in looks.indices) return true
    // A link's own bracket stands in between.
    if (looks[outside].link != looks[edge].link) return true
    val neighbour = text.text[line.first + outside]
    return !neighbour.isLetterOrDigit() && !neighbour.isSurrogate()
}

/** Adds a footnote, or words that open the same link or none. */
private fun StringBuilder.appendPiece(words: String, looks: List<CharacterLook>, startsLine: Boolean) {
    val note = looks.first().note
    val link = looks.first().link
    if (note != null) {
        // A "!" right before the note would make it a picture.
        if (endsWith('!')) insert(length - 1, '\\')
        append('[').append(escaped(note, startsLine = false)).append("](footnote:)")
        return
    }
    val written = withMarks(words, looks, startsLine)
    append(if (link == null) written else "[$written]($link)")
}

/** The mark of each look. */
private val Emphasis.mark get() = if (this == Emphasis.Bold) "**" else "*"

/**
 * [words] with their bold and italic. One look stays open while the other starts and ends inside it
 * ("***both** italic*"): marks closed and opened again in the middle of a word can't be read back.
 */
private fun withMarks(words: String, looks: List<CharacterLook>, startsLine: Boolean): String = buildString {
    val open = ArrayDeque<Emphasis>()
    fun closeDownTo(count: Int) {
        while (open.size > count) append(open.removeLast().mark)
    }
    for (run in runsOf(looks)) {
        // Step 1: close what ends here, and with it what was opened inside it.
        closeDownTo(open.takeWhile { looks[run.first].has(it) }.size)
        // Step 2: open what starts here, the look that lasts longest first.
        Emphasis.entries.filter { looks[run.first].has(it) && it !in open }
            .sortedByDescending { emphasis -> looks.drop(run.first).takeWhile { it.has(emphasis) }.size }
            .forEach {
                append(it.mark)
                open.addLast(it)
            }
        // Step 3: the words.
        val text = words.substring(run.first, run.last + 1).replace(FOOTNOTE_SIGN.toString(), "")
        append(escaped(text, startsLine && run.first == 0))
    }
    closeDownTo(0)
}

/** The words with a backslash before everything Markdown would read as a mark. */
internal fun escaped(words: String, startsLine: Boolean): String {
    val inside = buildString {
        for (character in words) {
            if (character in SPECIAL) append('\\')
            append(character)
        }
    }.replace(writtenCharacter, "\\\\&")
    if (!startsLine) return inside
    return inside
        .replace(markAtStart) { "\\" + it.value }
        .replace(underline) { "\\" + it.value }
        .replace(numberAtStart, "$1\\\\$2")
}
