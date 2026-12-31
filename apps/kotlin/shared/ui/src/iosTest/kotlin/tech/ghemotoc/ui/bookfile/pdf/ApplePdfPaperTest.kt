/*
 * Makes real PDFs with Apple's text and PDF classes (S1-E16-32), which only an iPhone simulator has.
 * The pages themselves are tested in :androidApp (BookPdfTest).
 * Who calls it: `./gradlew :shared:ui:iosSimulatorArm64Test` on a Mac, in .github/workflows/apps.yml.
 */
@file:OptIn(ExperimentalForeignApi::class)

package tech.ghemotoc.ui.bookfile.pdf

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.addressOf
import kotlinx.cinterop.convert
import kotlinx.cinterop.toKString
import kotlinx.cinterop.usePinned
import okio.ByteString.Companion.encodeUtf8
import okio.FileSystem
import okio.Path
import okio.Path.Companion.toPath
import okio.SYSTEM
import platform.CoreFoundation.CFDataCreate
import platform.CoreFoundation.CFRelease
import platform.CoreGraphics.CGDataProviderCreateWithCFData
import platform.CoreGraphics.CGDataProviderRelease
import platform.CoreGraphics.CGPDFDocumentCreateWithProvider
import platform.CoreGraphics.CGPDFDocumentGetNumberOfPages
import platform.CoreGraphics.CGPDFDocumentRelease
import platform.posix.getenv
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookCoverPicture
import tech.ghemotoc.ui.bookfile.BookFacts
import tech.ghemotoc.ui.bookfile.BookFilePlan
import tech.ghemotoc.ui.bookfile.BookFileWords
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.BookRun
import tech.ghemotoc.ui.bookfile.NamedLink
import tech.ghemotoc.ui.bookfile.OpenLicenceKind
import tech.ghemotoc.ui.bookfile.planBookFile
import tech.ghemotoc.ui.theme.GhemotocLightColors

/** The module's folder on the Mac, which the simulator can read; build.gradle.kts passes it on. */
private val moduleFolder: Path = checkNotNull(getenv("SHARED_UI_FOLDER")?.toKString()) { "SHARED_UI_FOLDER isn't set" }.toPath()

private fun font(name: String): ByteArray =
    FileSystem.SYSTEM.read(moduleFolder / "src/commonMain/composeResources/font/literata_$name.ttf") { readByteArray() }

private val fonts by lazy { PdfFonts(font("regular"), font("semibold"), font("italic")) }

/** The same sentence many times over, in scripts that run and break in different ways. */
private val books = mapOf(
    "en" to "It was a **dark** and *stormy* night, and [nobody](https://example.com/there) slept. ",
    "ro" to "Știa că țara începe acolo, dincolo de râu și de pădure. ",
    "ar" to "كان يا ما كان في قديم الزمان صبي يعيش في قرية صغيرة. ",
    "he" to "היה היה פעם ילד אחד שגר בכפר קטן ליד הנהר. ",
    "hi" to "एक समय की बात है, एक छोटे से गाँव में एक **लड़का** रहता था। ",
    "th" to "กาลครั้งหนึ่งนานมาแล้วมีเด็กชายคนหนึ่งอาศัยอยู่ในหมู่บ้านเล็กๆ ",
    "zh" to "从前有一个小村庄，村子里住着一个男孩。他每天早上都去河边看鸟。",
    "ja" to "昔々、ある小さな村に一人の男の子が住んでいました。",
)

private fun factsIn(languageCode: String) = BookFacts(
    title = "Les Misérables", author = "Victor Hugo", languageCode = languageCode,
    bookUrl = "https://example.com/s/les-miserables", chapterUrl = null, textChangedAt = "2026-12-01T10:00:00+00:00",
    isTranslation = false, translatorName = null, originalLanguageName = null, firstPublishedYear = 1862,
    source = NamedLink("Wikisource", "https://example.org/source"), licence = null, mustShareAlike = false,
    translationLicence = null, translationLicenceKind = OpenLicenceKind.BY, playCast = emptyList(),
)

private val words = BookFileWords(
    languageCode = "en", productName = "ghemotoc", coverDescription = "", byAuthor = "by Victor Hugo",
    translatedBy = "", translatedFromBy = "", holdsOneChapter = "", firstPublished = "First published in %1\$s.",
    originalFirstPublished = "", sourceEdition = "Source: %1\$s", sourceOnBookPage = "", shareAlikeCredit = "",
    credit = "", rights = "Free of copyright.", rightsOfTranslation = "", rightsOfOpenTranslation = emptyMap(),
    madeThisFile = "Made by ghemotoc.", readItOn = "Read it on %1\$s", contents = "Contents", characters = "Characters",
    lastLine = "Read and talk about it",
)

private fun bookIn(languageCode: String, sentence: String): BookFilePlan {
    val text = List(PARAGRAPHS) { sentence.repeat(SENTENCES).trim() }.joinToString("\n\n")
    val chapters = (1..2).map { BookChapterSource("Chapter $it", it, "Title $it", text, BookLayout.PROSE, false) }
    return planBookFile(factsIn(languageCode), chapters, words)
}

private const val PARAGRAPHS = 20
private const val SENTENCES = 8

private fun textIn(sentence: String, languageCode: String = "en", isRightToLeft: Boolean = false) =
    PdfText(listOf(BookRun(sentence)), PdfLanguage(languageCode, isRightToLeft), size = 11.5f, width = 300f)

private fun <T> onPaper(use: (PdfPaper) -> T): T = newPdfPaper(fonts, PAGE_WIDTH, PAGE_HEIGHT).use(use)

/** How many pages Apple's own reader finds; 0 for a broken file. */
private fun pagesIn(pdf: ByteArray): Int {
    val data = pdf.toUByteArray().usePinned { CFDataCreate(null, it.addressOf(0), pdf.size.convert()) }
    val provider = CGDataProviderCreateWithCFData(data)
    val document = CGPDFDocumentCreateWithProvider(provider)
    val count = CGPDFDocumentGetNumberOfPages(document).toInt()
    CGPDFDocumentRelease(document)
    CGDataProviderRelease(provider)
    data?.let { CFRelease(it) }
    return count
}

class ApplePdfPaperTest {
    @Test
    fun aBookInEachScriptIsAFileThatOpens() {
        val folder = moduleFolder / "build/book-pdfs"
        FileSystem.SYSTEM.createDirectories(folder)
        for ((languageCode, sentence) in books) {
            val plan = bookIn(languageCode, sentence)
            val cover = BookCoverPicture("a picture".encodeUtf8(), 1200, 1800)
            val made = writeBookPdf(plan, cover, GhemotocLightColors.meta, newPdfPaper(fonts, PAGE_WIDTH, PAGE_HEIGHT))
            val pdf = assertIs<BookPdfResult.Made>(made, languageCode).bytes
            // A person can look at the files: apps.yml keeps this folder.
            FileSystem.SYSTEM.write(folder / "$languageCode.pdf") { write(pdf) }
            assertTrue(pagesIn(pdf) > 8, "$languageCode has ${pagesIn(pdf)} pages")
            // Apple writes the day of making into its files (Vera, PRIVACY, 27 Dec 2026).
            val letters = CharArray(pdf.size) { (pdf[it].toInt() and 0xFF).toChar() }.concatToString()
            assertEquals(1, Regex("/CreationDate").findAll(letters).count(), "$languageCode: the day of making is in the file")
        }
    }

    @Test
    fun linesFillTheirRoomAndKeepEveryLetter() = onPaper { paper ->
        for ((languageCode, sentence) in books) {
            val isRightToLeft = languageCode in setOf("ar", "he")
            val text = textIn(sentence.repeat(6).trim(), languageCode, isRightToLeft)
            val lines = (paper.linesOf(text) as ApplePdfLines).lines
            assertTrue(lines.size > 2, "$languageCode has ${lines.size} lines")
            assertEquals(text.runs.single().text.length, lines.last().end, languageCode)
            assertEquals(lines.drop(1).map { it.start }, lines.dropLast(1).map { it.end }, languageCode)
            // A few points of a right-to-left line are the space at its end, which nobody sees.
            assertTrue(lines.all { it.left > -10f && it.left < text.width }, languageCode)
        }
    }

    @Test
    fun aNewLineStartsANewLine() = onPaper { paper ->
        assertEquals(3, paper.linesOf(textIn("One\nTwo\nThree")).lineCount)
    }

    @Test
    fun aLinkStandsWhereItsWordsAre() = onPaper { paper ->
        val runs = listOf(BookRun("Read "), BookRun("this", link = "https://example.com"), BookRun(" now"))
        val link = paper.linesOf(textIn("").copy(runs = runs)).linkedWords().single()
        assertEquals(0, link.line)
        assertTrue(link.left in 20f..40f && link.right in link.left + 10f..link.left + 40f, "$link")
    }

    @Test
    fun theLettersOfTheClassicsAreOnThePhone() = onPaper { paper ->
        for (letter in listOf("a", "ș", "ж", "ع", "ש", "क", "ก", "龍", "あ")) assertTrue(paper.hasLetter(letter), letter)
        // A place in Unicode that no letter has.
        assertFalse(paper.hasLetter("\u0378"))
    }
}
