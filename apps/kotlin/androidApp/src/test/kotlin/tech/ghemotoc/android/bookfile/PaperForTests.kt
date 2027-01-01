/*
 * A paper that keeps what is drawn as plain lists, so tests can read a book's pages (S1-E16-32).
 * Its file has the two forms phones write: Android's, with branches in its page tree, and Apple's,
 * with the day of making in it.
 * Who calls it: BookPdfTest.kt.
 */
package tech.ghemotoc.android.bookfile

import androidx.compose.ui.graphics.Color
import okio.ByteString
import tech.ghemotoc.ui.bookfile.pdf.PdfLinkedWords
import tech.ghemotoc.ui.bookfile.pdf.PdfLines
import tech.ghemotoc.ui.bookfile.pdf.PdfPaper
import tech.ghemotoc.ui.bookfile.pdf.PdfText

/** A date no finished file may hold. */
internal const val DAY_OF_MAKING = "20270131"

/** How wide a letter and how high a line are, as parts of the size. */
private const val LETTER_WIDTH = 0.5f
private const val LINE_HEIGHT = 1.5f

/** How low on a page the page number stands. */
private const val PAGE_NUMBER_TOP = 545f

/** How many pages hang on one branch. */
private const val PAGES_ON_A_BRANCH = 8

internal enum class PdfForm { ANDROID, APPLE }

/** One line on one page, counted from 1. */
internal data class DrawnLine(val page: Int, val words: String, val top: Float, val bottom: Float) {
    val isPageNumber get() = top >= PAGE_NUMBER_TOP && words.toIntOrNull() != null
}

/** A paragraph whose letters are all equally wide; it breaks between words. */
private class EqualLines(private val text: PdfText) : PdfLines {
    private val room = (text.width / (text.size * LETTER_WIDTH)).toInt()
    val lines: List<String> = text.runs.joinToString("") { it.text }.split('\n').flatMap(::broken)
    override val lineCount = lines.size

    override fun topOf(line: Int) = line * text.size * LINE_HEIGHT

    override fun linkedWords() = text.runs.mapNotNull { it.link }.map { PdfLinkedWords(0, 0f, text.size, it) }

    private fun broken(paragraph: String): List<String> {
        val lines = mutableListOf("")
        for (word in paragraph.split(' ')) {
            if (lines.last().isNotEmpty() && lines.last().length + word.length >= room) lines += ""
            lines[lines.lastIndex] = "${lines.last()} $word".trim()
        }
        return lines
    }
}

/** @param missingLetter a letter this phone doesn't have. */
internal class PaperForTests(
    private val form: PdfForm = PdfForm.ANDROID,
    private val missingLetter: String? = null,
) : PdfPaper {
    val drawn = mutableListOf<DrawnLine>()
    var pageCount = 0
        private set
    var isClosed = false
        private set

    override fun linesOf(text: PdfText): PdfLines = EqualLines(text)

    override fun hasLetter(letter: String) = letter != missingLetter

    override fun startPage() {
        pageCount++
    }

    override fun draw(lines: PdfLines, from: Int, until: Int, left: Float, top: Float) {
        val words = (lines as EqualLines).lines
        for (line in from..<until) {
            val lineTop = top + lines.topOf(line) - lines.topOf(from)
            drawn += DrawnLine(pageCount, words[line], lineTop, lineTop + lines.topOf(1))
        }
    }

    override fun drawRule(left: Float, top: Float, width: Float) = Unit

    /** Where pictures and squares were drawn, by their page. */
    val pictures = mutableListOf<Pair<Int, Float>>()
    var squareCount = 0
        private set

    override fun drawPicture(jpeg: ByteString, left: Float, top: Float, width: Float, height: Float) {
        pictures += pageCount to top + height
    }

    override fun drawSquare(left: Float, top: Float, side: Float, color: Color) {
        squareCount++
    }

    override fun endPage() = Unit

    override fun finish(): ByteArray = pdfWithPages(pageCount, form)

    override fun close() {
        isClosed = true
    }
}

/** A plain PDF with empty pages. */
private fun pdfWithPages(count: Int, form: PdfForm): ByteArray {
    val objects = sortedMapOf(1 to "<</Type /Catalog\n/Pages 2 0 R>>")
    val branches = (0..<count).chunked(if (form == PdfForm.ANDROID) PAGES_ON_A_BRANCH else count)
    val firstPage = 3 + branches.size
    objects[2] = "<</Type /Pages /Count $count /Kids [${branches.indices.joinToString(" ") { "${3 + it} 0 R" }}]>>"
    branches.forEachIndexed { index, pages ->
        val children = pages.joinToString("\n") { "${firstPage + it} 0 R" }
        objects[3 + index] = "<< /Type /Pages /Parent 2 0 R /Kids [ $children ] >>"
        for (page in pages) objects[firstPage + page] = "<</Type /Page /Parent ${3 + index} 0 R /Resources <</Font <<>>>>>>"
    }
    val info = firstPage + count
    // Apple writes a text with brackets and the date; Android 8 writes letters as numbers.
    objects[info] = when (form) {
        PdfForm.APPLE -> "<< /Producer (A \\) phone (17\\)) >>) /CreationDate (D:${DAY_OF_MAKING}120000Z00'00') >>"
        PdfForm.ANDROID -> "<</CreationDate (D:$DAY_OF_MAKING)/Producer <FEFF0041>>>"
    }
    val file = StringBuilder("%PDF-1.4\n")
    val table = StringBuilder("xref\n0 ${info + 1}\n0000000000 65535 f \n")
    for ((number, content) in objects) {
        table.append(file.length.toString().padStart(10, '0')).append(" 00000 n \n")
        file.append("$number 0 obj\n$content\nendobj\n")
    }
    val start = file.length
    file.append(table).append("trailer\n<</Size ${info + 1}\n/Root 1 0 R\n/Info $info 0 R>>\nstartxref\n$start\n%%EOF")
    return file.toString().toByteArray(Charsets.ISO_8859_1)
}

/** A PDF as text, one letter for each byte. */
internal fun ByteArray.asPdfText(): String = toString(Charsets.ISO_8859_1)

/** Letters as a PDF writes them in numbers. */
internal fun String.asHex(): String = encodeToByteArray().joinToString("") { "%02X".format(it) }
