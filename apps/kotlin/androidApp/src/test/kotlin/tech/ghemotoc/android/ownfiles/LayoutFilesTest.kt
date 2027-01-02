/*
 * Film scripts, songs and audio drama in the Word, PDF and EPUB files an app makes (S1-E16-93).
 * The texts are the ones the website's tests use (src/lib/word/layoutsToWord.test.ts and
 * src/lib/pdf/layoutsToPdf.test.ts), so the two stay the same.
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.ownfiles

import java.util.zip.ZipInputStream
import kotlin.math.roundToInt
import kotlin.test.Test
import kotlin.test.assertContains
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import okio.Buffer
import tech.ghemotoc.core.rules.ScriptKind
import tech.ghemotoc.ui.bookfile.BookBlock
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.chapterBlocks
import tech.ghemotoc.ui.bookfile.pdf.PdfAlign
import tech.ghemotoc.ui.bookfile.pdf.PdfLanguage
import tech.ghemotoc.ui.bookfile.pdf.PdfPiece
import tech.ghemotoc.ui.bookfile.pdf.PdfRoom
import tech.ghemotoc.ui.bookfile.pdf.PdfSheet
import tech.ghemotoc.ui.bookfile.pdf.piecesOf
import tech.ghemotoc.ui.ownfiles.OwnFile
import tech.ghemotoc.ui.ownfiles.OwnPart
import tech.ghemotoc.ui.ownfiles.writeWord

private const val SONG = "**\\[Chorus\\]**\\\nKeep the light on,\\\nkeep it on."
private const val SCRIPT = "### INT. Kitchen\n\n**Mara**\n\n> (quietly)\n>\n> You came back.\n\n## CUT TO:"

/** The room for text on an A4 page. */
private val A4_ROOM = PdfSheet.A4.width - 2 * PdfSheet.A4.margin

class LayoutFilesTest {
    private fun blocksOf(markdown: String, layout: BookLayout, isCentred: Boolean = false): List<BookBlock> =
        chapterBlocks(BookChapterSource("Chapter 1", 1, "", markdown, layout, isCentred))

    /** The paragraphs of the Word file, each as its own text. */
    private fun wordOf(blocks: List<BookBlock>): List<String> {
        val file = OwnFile("Lift", "Lia", "By Lia", emptyList(), "en", "2026-11-02T10:00:00Z", listOf(OwnPart("Chapter 1", null, blocks)))
        val bytes = Buffer().also { writeWord(file, emptyMap(), it) }
        val document = ZipInputStream(bytes.inputStream()).use { zip ->
            check(generateSequence { zip.nextEntry }.any { it.name == "word/document.xml" })
            zip.readBytes().decodeToString()
        }
        return Regex("<w:p>.*?</w:p>").findAll(document).map { it.value }.toList()
    }

    private fun List<String>.with(words: String): String = single { words in it }

    /** The paragraphs of the PDF, those that stay together one by one. */
    private fun pdfOf(blocks: List<BookBlock>): List<PdfPiece.Words> = piecesOf(blocks, PdfRoom(0f, A4_ROOM, PdfLanguage("en", false)))
        .flatMap { if (it is PdfPiece.Together) it.pieces else listOf(it) }
        .map { assertIs<PdfPiece.Words>(it) }

    private val PdfPiece.Words.letters: String get() = text.runs.joinToString("") { it.text }

    @Test
    fun `the name of a song's part stands small and bold above its lines, without brackets`() {
        val blocks = blocksOf(SONG, BookLayout.POEM)
        val word = wordOf(blocks)
        val name = word.with("Chorus")
        assertContains(name, "<w:b/>")
        assertContains(name, "<w:keepNext/>")
        assertContains(name, "<w:sz w:val=\"20\"/>")
        assertFalse("[" in name)
        assertFalse("Chorus" in word.with("Keep the light on,"))

        val pdf = pdfOf(blocks)
        assertEquals(listOf("Chorus", "Keep the light on,", "keep it on."), pdf.map { it.letters })
        assertEquals(10f, pdf.first().text.size)
    }

    @Test
    fun `the name stands in the middle of a centred song`() {
        val blocks = blocksOf(SONG, BookLayout.POEM, isCentred = true)
        assertContains(wordOf(blocks).with("Chorus"), "<w:jc w:val=\"center\"/>")
        assertEquals(PdfAlign.CENTRE, pdfOf(blocks).first().text.align)
    }

    @Test
    fun `the word of a sound stands where names do, not in capitals`() {
        val blocks = blocksOf("**\\[Sound\\]** Three knocks.", BookLayout.PLAY)
        val sound = wordOf(blocks).with("Three knocks.")
        assertContains(sound, "w:hanging=\"2160\"")
        assertContains(sound, ">Sound<")
        assertEquals("Sound  Three knocks.", pdfOf(blocks).single().letters)
    }

    @Test
    fun `a film script in Word is Courier 12 with a screenplay's margins and capitals`() {
        val word = wordOf(blocksOf(SCRIPT, BookLayout.SCRIPT))
        val name = word.with("Mara")
        for (part in listOf("Courier New", "<w:sz w:val=\"24\"/>", "<w:caps/>", "w:left=\"3168\"")) assertContains(name, part)
        assertFalse("<w:b/>" in name)
        assertContains(word.with("INT. Kitchen"), "<w:caps/>")
        assertContains(word.with("(quietly)"), "w:left=\"2304\" w:right=\"2736\"")
        assertContains(word.with("You came back."), "w:left=\"1440\" w:right=\"2160\"")
        assertFalse("<w:caps/>" in word.with("You came back."))
        assertContains(word.with("CUT TO:"), "<w:jc w:val=\"right\"/>")
    }

    @Test
    fun `a film script in a PDF has the same margins and capitals`() {
        val pdf = pdfOf(blocksOf(SCRIPT, BookLayout.SCRIPT))
        assertEquals(listOf("INT. KITCHEN", "MARA", "(quietly)", "You came back.", "CUT TO:"), pdf.map { it.letters })
        assertEquals(listOf(0, 158, 115, 72, 0), pdf.map { it.left.roundToInt() })
        assertEquals(listOf(24f, 12f, 0f, 0f, 12f), pdf.map { it.before })
        assertEquals(PdfAlign.END, pdf.last().text.align)
    }

    @Test
    fun `a list inside a film script keeps its ordinary look, and no word is lost`() {
        val blocks = blocksOf("> - one\n> - two\n\nMara waits[A note.](footnote:).", BookLayout.SCRIPT)
        assertIs<BookBlock.Quote>(blocks[0])
        val action = assertIs<BookBlock.ScriptLine>(blocks[1])
        assertEquals(ScriptKind.ACTION, action.kind)
        assertEquals(BookRun("1", noteNumber = 1), action.runs[1])
        assertEquals(BookBlock.Notes(listOf("A note.")), blocks[2])
    }
}
