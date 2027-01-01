/*
 * Reads the look of the words inside one block: bold, italic, links, line breaks and footnotes
 * (APPS-HUB-3; the inline half of the website's src/features/writing/lib/chapterMarkdown.ts).
 * Who calls it: ChapterMarkdown.kt, once for each paragraph and heading.
 * What it calls next: nothing.
 *
 * Bold and italic follow CommonMark's rule for * and _ (spec 0.31, section 6.2): a mark opens when
 * words follow it and closes when words come before it, and marks pair from the inside out.
 */
package tech.ghemotoc.ui.reader

/** The address every footnote carries; the note itself is written where a link has its words. */
private const val FOOTNOTE_ADDRESS = "footnote:"

/** The only links the reader opens, as on the website (src/lib/safe-links.ts). */
private val openableLink = Regex("^(https?://|mailto:)", RegexOption.IGNORE_CASE)

/** An address in brackets after a link's words, with an optional title: (address "title"). */
private val addressAfterWords = Regex("""\(\s*(?:<([^<>\n]*)>|([^\s()]*(?:\([^\s()]*\)[^\s()]*)*))(?:\s+["'(][^"')]*["')])?\s*\)""")

/** A character written by its code, such as &amp; or &#8212;. */
private val writtenCharacter = Regex("&(?:#([0-9]{1,7})|([a-z]+));")

/** The names CommonMark text from the editor and the classics uses. */
private val characterNames = mapOf("amp" to "&", "lt" to "<", "gt" to ">", "quot" to "\"", "nbsp" to "\u00A0")

/** Characters a backslash can make ordinary. */
private const val PUNCTUATION = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"

/** Characters that can start something; every other one is a plain letter. */
private const val STARTERS = "\\\n`&![*_"

/** Counts a chapter's footnotes in the order they are read. */
class FootnoteCounter {
    private var last = 0

    /** The next footnote's number. */
    fun next(): Int = ++last
}

/** Part of a line while it is being read: finished runs, or marks still looking for a partner. */
private class Piece(
    var text: String,
    val fixedRun: TextRun? = null,
    val mark: Char? = null,
    val canOpen: Boolean = false,
    val canClose: Boolean = false,
    var isBold: Boolean = false,
    var isItalic: Boolean = false,
    var link: String? = null,
)

/**
 * Reads the runs of one block.
 *
 * @param source the block's Markdown, without its own mark (">", "-", "##").
 * @param footnotes the chapter's count so far.
 * @return the runs, neighbours with the same look joined.
 */
fun inlineRuns(source: String, footnotes: FootnoteCounter): List<TextRun> =
    joined(InlineReader(source, footnotes).read())

/** Turns the pieces into runs and joins neighbours that look the same. */
private fun joined(pieces: List<Piece>): List<TextRun> {
    val runs = mutableListOf<TextRun>()
    for (piece in pieces) {
        val run = piece.fixedRun ?: TextRun.Words(piece.text, piece.isBold, piece.isItalic, piece.link)
        val before = runs.lastOrNull()
        when {
            run is TextRun.Words && run.text.isEmpty() -> Unit
            run is TextRun.Words && before is TextRun.Words && before.copy(text = "") == run.copy(text = "") ->
                runs[runs.lastIndex] = before.copy(text = before.text + run.text)
            else -> runs.add(run)
        }
    }
    return runs
}

/** Reads one block from left to right. */
private class InlineReader(private val source: String, private val footnotes: FootnoteCounter) {
    private val pieces = mutableListOf<Piece>()
    private var at = 0

    /** Reads to the end and pairs the marks. */
    fun read(): List<Piece> {
        while (at < source.length) readNext()
        pairMarks(pieces)
        return pieces
    }

    /** Reads one thing: an escape, a break, marks, a link or a stretch of plain letters. */
    private fun readNext() {
        val isRead = when (source[at]) {
            '\\' -> readEscape()
            '\n' -> readNewLine()
            '`' -> readCode()
            '&' -> readWrittenCharacter()
            '!' -> source.getOrNull(at + 1) == '[' && readBracket(at + 1, isPicture = true)
            '[' -> readBracket(at, isPicture = false)
            '*', '_' -> readMarks()
            else -> false
        }
        if (!isRead) readPlainLetters()
    }

    /** Takes the letters up to the next starter in one go: some classics have a whole chapter in one paragraph. */
    private fun readPlainLetters() {
        var end = at + 1
        while (end < source.length && source[end] !in STARTERS) end++
        addWords(source.substring(at, end))
        at = end
    }

    /** The row of equal characters that starts at [at]: "**" or "```". */
    private fun rowOfMarks(): String {
        var end = at
        while (end < source.length && source[end] == source[at]) end++
        return source.substring(at, end)
    }

    /** Adds plain words, onto the plain words before them when there are any. */
    private fun addWords(text: String) {
        val before = pieces.lastOrNull()
        val isPlain = before != null && before.fixedRun == null && before.mark == null && before.link == null
        if (isPlain && !before.isBold && !before.isItalic) before.text += text else pieces.add(Piece(text))
    }

    /** "\*" is a plain star; a backslash at the end of a line is a line break. */
    private fun readEscape(): Boolean {
        val next = source.getOrNull(at + 1) ?: return false
        if (next == '\n') {
            pieces.add(Piece("", TextRun.LineBreak))
        } else {
            if (next !in PUNCTUATION) return false
            addWords(next.toString())
        }
        at += 2
        return true
    }

    /** Two spaces before a new line make a line break; one new line alone stays as it is. */
    private fun readNewLine(): Boolean {
        val before = pieces.lastOrNull()
        val spaces = before?.takeIf { it.fixedRun == null }?.text?.takeLastWhile { it == ' ' }?.length ?: 0
        before?.takeIf { it.fixedRun == null }?.let { it.text = it.text.dropLast(spaces) }
        if (spaces >= 2) pieces.add(Piece("", TextRun.LineBreak)) else addWords("\n")
        at++
        return true
    }

    /** `Code` has no look of its own here: its words stay. */
    private fun readCode(): Boolean {
        val fence = rowOfMarks()
        val end = source.indexOf(fence, at + fence.length)
        if (end < 0) {
            addWords(fence)
            at += fence.length
            return true
        }
        addWords(source.substring(at + fence.length, end))
        at = end + fence.length
        return true
    }

    /** "&nbsp;" and "&#8212;" as the characters they stand for. */
    private fun readWrittenCharacter(): Boolean {
        val match = writtenCharacter.matchAt(source, at) ?: return false
        val code = match.groupValues[1].toIntOrNull()
        // Codes past the first plane need two Kotlin characters, and no chapter has one: left as typed.
        val character = if (code == null) characterNames[match.groupValues[2]] else code.takeIf { it in 1..0xFFFF }?.toChar()?.toString()
        addWords(character ?: return false)
        at = match.range.last + 1
        return true
    }

    /**
     * A link, a footnote or a picture inside a line.
     *
     * @param opening where "[" is.
     */
    private fun readBracket(opening: Int, isPicture: Boolean): Boolean {
        val closing = closingBracket(opening) ?: return false
        val address = addressAfterWords.matchAt(source, closing + 1) ?: return false
        val words = source.substring(opening + 1, closing)
        val target = address.groupValues[1].ifEmpty { address.groupValues[2] }
        at = address.range.last + 1
        when {
            isPicture -> addWords(plain(words))
            target == FOOTNOTE_ADDRESS -> addFootnote(words)
            openableLink.containsMatchIn(target) -> addLink(words, target)
            // A link the site refuses: the words stay, the address goes.
            else -> addWords(plain(words))
        }
        return true
    }

    /** The "]" that closes the "[" at [opening], or null. */
    private fun closingBracket(opening: Int): Int? {
        var depth = 0
        var place = opening
        while (place < source.length) {
            when (source[place]) {
                '\\' -> place++
                '[' -> depth++
                ']' -> if (--depth == 0) return place
            }
            place++
        }
        return null
    }

    /** The words of a piece of Markdown, without any look. */
    private fun plain(markdown: String): String = inlineRuns(markdown, FootnoteCounter()).plainText

    /** A footnote's mark; a note with no words is left out. */
    private fun addFootnote(words: String) {
        val note = plain(words).replace(Regex("\\s+"), " ").trim()
        if (note.isNotEmpty()) pieces.add(Piece("", TextRun.Footnote(footnotes.next(), note)))
    }

    /** A link's words keep their bold and italic. */
    private fun addLink(words: String, address: String) {
        val inside = InlineReader(words, footnotes).read()
        inside.forEach { it.link = address }
        // Its marks were paired inside the link, so none of them may pair with one outside.
        pieces.addAll(inside.map { if (it.mark == null) it else Piece(it.text, link = address) })
    }

    /** A row of * or _, with whether it can start or end a look. */
    private fun readMarks(): Boolean {
        val mark = source[at]
        val row = rowOfMarks()
        val before = source.getOrNull(at - 1) ?: ' '
        val after = source.getOrNull(at + row.length) ?: ' '
        val leansRight = !after.isGap() && (!after.isSign() || before.isGap() || before.isSign())
        val leansLeft = !before.isGap() && (!before.isSign() || after.isGap() || after.isSign())
        // An underscore inside a word ("snake_case") is only an underscore.
        val isStar = mark == '*'
        val canOpen = leansRight && (isStar || !leansLeft || before.isSign())
        val canClose = leansLeft && (isStar || !leansRight || after.isSign())
        pieces.add(Piece(row, mark = mark, canOpen = canOpen, canClose = canClose))
        at += row.length
        return true
    }
}

/** A space, a new line or the edge of the text. */
private fun Char.isGap(): Boolean = isWhitespace()

/** Punctuation, which decides which way a mark leans. */
private fun Char.isSign(): Boolean = !isLetterOrDigit() && !isWhitespace()

/** Pairs every closing mark with the nearest one that can open it. */
private fun pairMarks(pieces: List<Piece>) {
    var closer = 0
    while (closer < pieces.size) {
        val closing = pieces[closer]
        val opener = if (closing.canClose && closing.text.isNotEmpty()) openerFor(pieces, closer) else null
        if (opener == null) {
            closer++
            continue
        }
        applyLook(pieces, opener, closer)
        // What is left of a longer row may close another look, so it is tried again.
        if (closing.text.isEmpty()) closer++
    }
}

/** The nearest mark before [closer] that it can pair with, or null. */
private fun openerFor(pieces: List<Piece>, closer: Int): Int? {
    val closing = pieces[closer]
    return (closer - 1 downTo 0).firstOrNull { index ->
        val opening = pieces[index]
        val isPartner = opening.mark == closing.mark && opening.canOpen && opening.text.isNotEmpty()
        isPartner && !breaksRuleOfThree(opening, closing)
    }
}

/** CommonMark's rule of three, so "*one**two*" reads as people expect. */
private fun breaksRuleOfThree(opening: Piece, closing: Piece): Boolean {
    val worksBothWays = (opening.canOpen && opening.canClose) || (closing.canOpen && closing.canClose)
    val isMultiple = (opening.text.length + closing.text.length) % 3 == 0
    val bothAreMultiples = opening.text.length % 3 == 0 && closing.text.length % 3 == 0
    return worksBothWays && isMultiple && !bothAreMultiples
}

/** Two marks each side are bold, one is italic; the marks used up disappear. */
private fun applyLook(pieces: List<Piece>, opener: Int, closer: Int) {
    val opening = pieces[opener]
    val closing = pieces[closer]
    val isBold = opening.text.length >= 2 && closing.text.length >= 2
    for (index in opener + 1 until closer) {
        if (isBold) pieces[index].isBold = true else pieces[index].isItalic = true
    }
    val used = if (isBold) 2 else 1
    opening.text = opening.text.dropLast(used)
    closing.text = closing.text.dropLast(used)
}
