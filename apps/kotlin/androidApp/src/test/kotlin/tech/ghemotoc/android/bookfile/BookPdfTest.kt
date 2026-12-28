/*
 * Tests the pages of a downloaded classic's PDF without a phone's PDF maker (S1-E16-32): where
 * each piece stands, the page numbers, and what is added to the phone's file.
 * Who calls it: `./gradlew :androidApp:testDebugUnitTest`.
 */
package tech.ghemotoc.android.bookfile

import androidx.compose.ui.graphics.Color
import okio.ByteString.Companion.encodeUtf8
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookCoverPicture
import tech.ghemotoc.ui.bookfile.BookFacts
import tech.ghemotoc.ui.bookfile.BookFilePlan
import tech.ghemotoc.ui.bookfile.BookFileWords
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.NamedLink
import tech.ghemotoc.ui.bookfile.OpenLicenceKind
import tech.ghemotoc.ui.bookfile.pdf.BookPdfResult
import tech.ghemotoc.ui.bookfile.pdf.NoPdfReason
import tech.ghemotoc.ui.bookfile.pdf.PdfPaper
import tech.ghemotoc.ui.bookfile.pdf.writeBookPdf
import tech.ghemotoc.ui.bookfile.planBookFile

/** Where the text's room ends on an A5 page with a margin of 50 points. */
private const val TEXT_END = 545.28f + 0.5f

private val cover = BookCoverPicture("a picture".encodeUtf8(), 1200, 1800)

private val facts = BookFacts(
    title = "Les Misérables",
    author = "Victor Hugo",
    languageCode = "fr",
    bookUrl = "https://example.com/s/les-miserables",
    chapterUrl = null,
    textChangedAt = "2026-12-01T10:00:00+00:00",
    isTranslation = false,
    translatorName = null,
    originalLanguageName = null,
    firstPublishedYear = 1862,
    source = NamedLink("Wikisource", "https://example.org/source"),
    licence = null,
    mustShareAlike = false,
    translationLicence = null,
    translationLicenceKind = OpenLicenceKind.BY,
    playCast = emptyList(),
)

private val words = BookFileWords(
    languageCode = "en",
    productName = "ghemotoc",
    coverDescription = "Cover",
    byAuthor = "by Victor Hugo",
    translatedBy = "",
    translatedFromBy = "",
    holdsOneChapter = "",
    firstPublished = "First published in %1\$s.",
    originalFirstPublished = "",
    sourceEdition = "Source: %1\$s",
    sourceOnBookPage = "",
    shareAlikeCredit = "",
    credit = "",
    rights = "Free of copyright.",
    rightsOfTranslation = "",
    rightsOfOpenTranslation = emptyMap(),
    madeThisFile = "Made by ghemotoc.",
    readItOn = "Read it on %1\$s",
    contents = "Contents",
    characters = "Characters",
    lastLine = "Read and talk about it",
)

private fun chapter(number: Int, markdown: String) =
    BookChapterSource("Chapter $number", number, "Title $number", markdown, BookLayout.PROSE, false)

private fun bookOf(vararg markdown: String): BookFilePlan =
    planBookFile(facts, markdown.mapIndexed { index, text -> chapter(index + 1, text) }, words)

private val longText = List(40) { "It was a dark and stormy night, and nobody slept. ".repeat(6).trim() }.joinToString("\n\n")

private fun write(plan: BookFilePlan, paper: PdfPaper) = writeBookPdf(plan, cover, Color.Gray, paper)

private fun bytesOf(plan: BookFilePlan, paper: PdfPaper) = (write(plan, paper) as BookPdfResult.Made).bytes

class BookPdfTest {
    @Test
    fun theContentsNameThePageEachChapterStartsOn() {
        val paper = PaperForTests()
        bytesOf(bookOf(longText, longText, "The end."), paper)
        for (number in 1..3) {
            val row = paper.drawn.single { it.words.endsWith("Title $number") && it.page == 4 }
            val pageInContents = paper.drawn.single { it.page == 4 && it.top == row.top && it.words.toIntOrNull() != null }
            val start = paper.drawn.single { it.words == "Title $number" && it.page != 4 }
            assertEquals("Chapter $number", start.page.toString(), pageInContents.words)
        }
        assertTrue("The book is too short to test page breaks", paper.pageCount > 10)
    }

    @Test
    fun everyLineStandsInTheRoomForTextAndInItsOrder() {
        val paper = PaperForTests()
        bytesOf(bookOf(longText), paper)
        val lines = paper.drawn.filterNot { it.isPageNumber || it.words == "ghemotoc" }
        val tooLow = lines.filter { it.bottom > TEXT_END }
        assertEquals("Lines run into the page number", emptyList<DrawnLine>(), tooLow)
        val text = lines.filter { it.page > 4 }.joinToString(" ") { it.words }
        assertTrue("Words are lost at a page break", longText.replace("\n\n", " ") in text.replace(Regex("\\s+"), " "))
    }

    @Test
    fun linksChaptersAndLanguageAreAdded() {
        val pdf = bytesOf(bookOf("A [link](https://example.com/there).", "Two."), PaperForTests()).asPdfText()
        for (address in listOf("https://example.com/there", facts.bookUrl, "https://example.org/source")) {
            assertTrue("No link to $address", "/URI <${address.asHex()}>" in pdf)
        }
        assertTrue("/Lang <${"fr".asHex()}>" in pdf)
        assertEquals("Lines of the chapter list", 2, Regex("/Title <FEFF[0-9A-F]+> /Parent").findAll(pdf).count())
        assertTrue("The cover is missing", "/DCTDecode /Width 1200 /Height 1800" in pdf && "a picture" in pdf)
    }

    @Test
    fun theFileSaysWhenTheTextChangedAndNeverWhenItWasMade() {
        for (form in PdfForm.entries) {
            val pdf = bytesOf(bookOf("One."), PaperForTests(form)).asPdfText()
            assertFalse("$form: the day of the download is in the file", DAY_OF_MAKING in pdf)
            assertEquals("$form", 1, Regex("/CreationDate <${"D:20261201".asHex()}>").findAll(pdf).count())
        }
    }

    @Test
    fun everyAddedPartStandsWhereTheTableSays() {
        for (form in PdfForm.entries) {
            val pdf = bytesOf(bookOf("One.", "Two."), PaperForTests(form)).asPdfText()
            val table = pdf.substring(pdf.substringAfterLast("startxref\n").substringBefore("\n").toInt())
            assertTrue(table.startsWith("xref\n"))
            val rows = Regex("(\\d+) 1\n(\\d{10}) 00000 n ").findAll(table).toList()
            assertTrue("$form: nothing was added", rows.size > 10)
            for (row in rows) {
                val (number, address) = row.destructured
                assertTrue("$form: object $number isn't at $address", pdf.startsWith("$number 0 obj\n", address.toInt()))
            }
        }
    }

    @Test
    fun aBookThisPhoneCantPrintSaysWhy() {
        val withoutLetter = PaperForTests(missingLetter = "ж")
        assertEquals(BookPdfResult.NotPossible(NoPdfReason.LETTERS), write(bookOf("Ружьё"), withoutLetter))
        assertTrue("The phone's memory is still held", withoutLetter.isClosed)
        val tooLong = bookOf("word ".repeat(900_000))
        assertEquals(BookPdfResult.NotPossible(NoPdfReason.LENGTH), write(tooLong, PaperForTests()))
    }

    @Test
    fun aFileOfAnotherFormIsRefused() {
        val paper = object : PdfPaper by PaperForTests() {
            override fun finish() = "%PDF-1.5\nno table here".encodeToByteArray()
        }
        assertThrows(okio.IOException::class.java) { write(bookOf("One."), paper) }
    }

    @Test
    fun aStopInTheMiddleClosesThePaper() {
        val paper = PaperForTests()
        assertThrows(IllegalStateException::class.java) {
            writeBookPdf(bookOf("One."), cover, Color.Gray, paper) { error("Stopped") }
        }
        assertTrue(paper.isClosed)
    }
}
