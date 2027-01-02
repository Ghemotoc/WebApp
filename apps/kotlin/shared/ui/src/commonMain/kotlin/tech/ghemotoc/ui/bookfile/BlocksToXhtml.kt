/*
 * Writes the pieces of a chapter as XHTML, the language of an EPUB's pages (S1-E16-32; the first
 * half of the website's src/lib/book-file/bookFileToEpub.ts).
 * Who calls it: BookEpub.kt.
 * What it calls next: nothing.
 */
package tech.ghemotoc.ui.bookfile

/** Pieces one under another. */
internal fun blocksToXhtml(blocks: List<BookBlock>): String = blocks.joinToString("\n", transform = ::blockToXhtml)

/** Runs one after another. */
internal fun runsToXhtml(runs: List<BookRun>): String = runs.joinToString("", transform = ::runToXhtml)

/** One run: its words, then its look, then its link; or a footnote's raised number. */
private fun runToXhtml(run: BookRun): String {
    val number = run.noteNumber
    if (number != null) {
        return """<sup><a id="note-ref-$number" href="#note-$number" epub:type="noteref" role="doc-noteref">$number</a></sup>"""
    }
    var words = escapeXml(run.text).replace("\n", "<br/>")
    if (run.isItalic) words = "<em>$words</em>"
    if (run.isBold) words = "<strong>$words</strong>"
    return if (run.link == null) words else """<a href="${escapeXml(run.link)}">$words</a>"""
}

private fun blockToXhtml(block: BookBlock): String = when (block) {
    is BookBlock.Paragraph -> "<p>${runsToXhtml(block.runs)}</p>"
    is BookBlock.Heading -> {
        val centred = if (block.isCentred) " class=\"centred\"" else ""
        "<h${block.level}$centred>${runsToXhtml(block.runs)}</h${block.level}>"
    }
    BookBlock.SceneBreak -> "<hr/>"
    is BookBlock.Quote -> "<blockquote>${blocksToXhtml(block.blocks)}</blockquote>"
    is BookBlock.ItemList -> listToXhtml(block)
    is BookBlock.Stanza -> stanzaToXhtml(block)
    is BookBlock.Speech ->
        """<p class="speech"><span class="name">${escapeXml(block.name)}</span> ${runsToXhtml(block.runs)}</p>"""
    is BookBlock.Sound -> """<p class="speech"><strong>${escapeXml(block.word)}</strong> ${runsToXhtml(block.runs)}</p>"""
    // Classics have no film scripts, as on the website; the words would still be there.
    is BookBlock.ScriptLine -> "<p>${runsToXhtml(block.runs)}</p>"
    is BookBlock.Direction ->
        """<p class="direction${if (block.isCentred) " centred" else ""}">${runsToXhtml(block.runs)}</p>"""
    is BookBlock.Notes -> notesToXhtml(block.notes)
    // An EPUB is only made of a classic, whose text holds none of these; they leave their words.
    is BookBlock.Picture -> "<p><em>${escapeXml(block.description)}</em></p>"
    is BookBlock.Line -> "<p>${runsToXhtml(block.runs)}</p>"
    is BookBlock.Face -> "<h2>${escapeXml(block.name)}</h2>"
}

/** A list, numbered from its first number. */
private fun listToXhtml(block: BookBlock.ItemList): String {
    val items = block.items.joinToString("") { "<li>${blocksToXhtml(it)}</li>" }
    return when (block.firstNumber) {
        null -> "<ul>$items</ul>"
        1 -> "<ol>$items</ol>"
        else -> """<ol start="${block.firstNumber}">$items</ol>"""
    }
}

/** A stanza: each line its own paragraph, so a long line wraps under itself. */
private fun stanzaToXhtml(block: BookBlock.Stanza): String {
    val lines = block.lines.joinToString("") { line ->
        val indent = if (line.indentSteps == 0) "" else " class=\"in-${line.indentSteps}\""
        // An empty line keeps its height.
        "<p$indent>${runsToXhtml(line.runs).ifEmpty { "&#160;" }}</p>"
    }
    val name = block.name?.let { "<p><strong>${escapeXml(it)}</strong></p>" }.orEmpty()
    return """<div class="stanza${if (block.isCentred) " centred" else ""}">$name$lines</div>"""
}

/** The notes after the text, each with a link back to its number. */
private fun notesToXhtml(notes: List<String>): String {
    val items = notes.withIndex().joinToString("\n") { (index, note) ->
        val number = index + 1
        val back = """<a href="#note-ref-$number" role="doc-backlink">$number.</a>"""
        """<aside id="note-$number" epub:type="endnote" role="doc-endnote"><p>$back ${escapeXml(note)}</p></aside>"""
    }
    return "<section class=\"notes\" epub:type=\"endnotes\" role=\"doc-endnotes\">\n<hr/>\n$items\n</section>"
}
