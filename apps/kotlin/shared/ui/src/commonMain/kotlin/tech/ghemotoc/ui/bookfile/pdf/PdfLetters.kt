/*
 * Says whether a phone can print a book, and cleans its words for the PDF (S1-E16-32; the website's
 * src/lib/book-file/pdf/cleanPdfText.ts and planForPdf.ts).
 *
 * Phones hold different fonts, and an old one holds fewer. A box in the middle of a word is worse
 * than no PDF, so the phone is asked letter by letter, and the EPUB is always there.
 * Who calls it: BookPdf.kt.
 * What it calls next: the phone's PdfPaper.
 */
package tech.ghemotoc.ui.bookfile.pdf

import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookFilePlan
import tech.ghemotoc.ui.bookfile.BookPage
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.isInCapitals

/** Why a book has no PDF on this phone. */
enum class NoPdfReason { LETTERS, LENGTH }

/** The most letters a PDF takes, as on the website; War and Peace has 3.2 million. */
const val PDF_LETTER_LIMIT = 4_000_000

/** The last of the control letters at the start of the alphabet's table, and the second group of them. */
private const val LAST_CONTROL = '\u001F'
private val laterControls = '\u007F'..'\u009F'

/** Marks that print nothing: line-break hints, direction marks, byte-order marks and look signs. */
private val invisibleMarks = setOf('\u00AD', '\u200B', '\u200E', '\u200F', '\uFEFF') +
    ('\u202A'..'\u202E') + ('\u2060'..'\u2069') + ('\uFE00'..'\uFE0F')

/** Joiners shape the letters beside them and have no form of their own. */
private val joiners = setOf('\u200C', '\u200D')

/** Words as the PDF prints them: without the marks that some fonts draw as an empty box. */
internal fun cleanForPdf(text: String): String = buildString(text.length) {
    for (letter in text) {
        when {
            letter == '\t' -> append(' ')
            letter == '\n' -> append(letter)
            letter <= LAST_CONTROL || letter in laterControls || letter in invisibleMarks -> Unit
            else -> append(letter)
        }
    }
}

/** Every text of a book, one after another. */
internal fun wordsOf(plan: BookFilePlan): Sequence<String> = plan.pages.asSequence().flatMap(::wordsOf)

private fun wordsOf(page: BookPage): Sequence<String> = when (page) {
    is BookPage.Cover -> emptySequence()
    is BookPage.Title -> sequenceOf(page.title, page.author, page.translatorLine.orEmpty(), page.madeBy)
    is BookPage.Publisher -> page.paragraphs.asSequence().flatMap(::wordsOf)
    is BookPage.Contents -> sequenceOf(page.heading) + page.entries.asSequence().map { it.onOneLine }
    is BookPage.Last -> sequenceOf(page.line, page.linkText)
    is BookPage.Chapter -> sequence {
        yield(page.heading.onOneLine)
        page.cast?.let { cast -> yield(cast.heading + cast.members.joinToString("") { it.name + it.note }) }
        yieldAll(page.blocks.asSequence().flatMap(::wordsOf))
    }
}

private fun wordsOf(runs: List<BookRun>): Sequence<String> = runs.asSequence().map { it.text }

internal fun wordsOf(block: BookBlock): Sequence<String> = when (block) {
    is BookBlock.Paragraph -> wordsOf(block.runs)
    is BookBlock.Heading -> wordsOf(block.runs)
    BookBlock.SceneBreak -> emptySequence()
    is BookBlock.Quote -> block.blocks.asSequence().flatMap(::wordsOf)
    is BookBlock.ItemList -> block.items.asSequence().flatten().flatMap(::wordsOf)
    is BookBlock.Stanza -> sequenceOf(block.name.orEmpty()) + block.lines.asSequence().flatMap { wordsOf(it.runs) }
    is BookBlock.Speech -> sequenceOf(block.name.uppercase()) + wordsOf(block.runs)
    is BookBlock.Sound -> sequenceOf(block.word) + wordsOf(block.runs)
    is BookBlock.ScriptLine -> wordsOf(block.runs).map { if (block.kind.isInCapitals) it.uppercase() else it }
    is BookBlock.Direction -> wordsOf(block.runs)
    is BookBlock.Notes -> block.notes.asSequence()
    is BookBlock.Picture -> sequenceOf(block.missingLine)
    is BookBlock.Line -> wordsOf(block.runs)
    is BookBlock.Face -> sequenceOf(block.name, block.initials)
}

/**
 * Why this phone can't print the book, or null when it can.
 *
 * @param hasLetter asks the phone for one letter; each letter is asked for once.
 */
fun noPdfReasonFor(plan: BookFilePlan, hasLetter: (String) -> Boolean): NoPdfReason? = noPdfReasonFor(wordsOf(plan), hasLetter)

/** The same for any [texts]. */
internal fun noPdfReasonFor(texts: Sequence<String>, hasLetter: (String) -> Boolean): NoPdfReason? {
    val known = mutableSetOf<String>()
    var length = 0
    for (words in texts) {
        val text = cleanForPdf(words)
        length += text.length
        if (length > PDF_LETTER_LIMIT) return NoPdfReason.LENGTH
        var index = 0
        while (index < text.length) {
            val letter = letterAt(text, index)
            index += letter.length
            val needsNoForm = letter.first().isWhitespace() || letter.first() in joiners
            if (!needsNoForm && known.add(letter) && !hasLetter(letter)) return NoPdfReason.LETTERS
        }
    }
    return null
}

/** The letter at [index]; rare ones take two Kotlin characters. */
private fun letterAt(text: String, index: Int): String {
    val isPair = text[index].isHighSurrogate() && text.getOrNull(index + 1)?.isLowSurrogate() == true
    return text.substring(index, index + if (isPair) 2 else 1)
}
