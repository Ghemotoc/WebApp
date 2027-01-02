/*
 * Tests that a downloaded classic is the same file in the apps as on the website (S1-E16-32).
 * Who calls it: `./gradlew :androidApp:testDebugUnitTest`. The website runs the same cases in
 * src/features/classic-download/lib/bookFileCases.test.ts.
 */
package tech.ghemotoc.android.bookfile

import java.io.ByteArrayInputStream
import java.io.File
import java.util.zip.ZipInputStream
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import okio.Buffer
import okio.ByteString.Companion.toByteString
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.ghemotoc.core.api.CastMember
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.ui.bookfile.BookChapterSource
import tech.ghemotoc.ui.bookfile.BookFacts
import tech.ghemotoc.ui.bookfile.BookFileWords
import tech.ghemotoc.ui.bookfile.BookLayout
import tech.ghemotoc.ui.bookfile.NamedLink
import tech.ghemotoc.ui.bookfile.OpenLicenceKind
import tech.ghemotoc.ui.bookfile.classicFileName
import tech.ghemotoc.ui.bookfile.planBookFile
import tech.ghemotoc.ui.bookfile.sourceTitleWithSite
import tech.ghemotoc.ui.bookfile.writeBookEpub

/** The shared cases, from the repository's root. */
private val casesFile = File("../../../contracts/rule-cases/book-file.json")

private const val COVER = "OEBPS/images/cover.jpg"

private fun JsonObject.text(name: String): String = getValue(name).jsonPrimitive.content

private fun JsonObject.textOrNull(name: String): String? =
    getValue(name).takeUnless { it is JsonNull }?.jsonPrimitive?.content

private fun JsonObject.objectOrNull(name: String): JsonObject? = getValue(name) as? JsonObject

private fun JsonObject.link(name: String): NamedLink? =
    objectOrNull(name)?.let { NamedLink(it["name"]?.jsonPrimitive?.content ?: it.text("title"), it.text("url")) }

private fun linesOf(files: JsonElement): Map<String, String> =
    files.jsonObject.mapValues { (_, lines) -> lines.jsonArray.joinToString("\n") { it.jsonPrimitive.content } }

/** The license kinds as the case file writes them. */
private val licenceKinds = mapOf("by" to OpenLicenceKind.BY, "by-sa" to OpenLicenceKind.BY_SA, "zero" to OpenLicenceKind.ZERO)

private fun factsOf(json: JsonObject) = BookFacts(
    title = json.text("title"),
    author = json.text("author"),
    languageCode = json.text("languageCode"),
    bookUrl = json.text("bookUrl"),
    chapterUrl = json.textOrNull("chapterUrl"),
    textChangedAt = json.text("textChangedAt"),
    isTranslation = json.getValue("isTranslation").jsonPrimitive.boolean,
    translatorName = json.textOrNull("translatorName"),
    originalLanguageName = json.textOrNull("originalLanguageName"),
    firstPublishedYear = json.textOrNull("firstPublishedYear")?.toInt(),
    source = json.link("source"),
    licence = json.link("licence"),
    mustShareAlike = json.objectOrNull("licence")?.getValue("mustShareAlike")?.jsonPrimitive?.boolean == true,
    translationLicence = json.link("translationLicence"),
    translationLicenceKind = licenceKinds.getValue(json.objectOrNull("translationLicence")?.text("kind") ?: "by"),
    playCast = json.getValue("playCast").jsonArray.map { CastMember(it.jsonObject.text("name"), it.jsonObject.text("note")) },
)

private fun wordsOf(json: JsonObject) = BookFileWords(
    languageCode = json.text("languageCode"),
    productName = json.text("productName"),
    coverDescription = json.text("coverDescription"),
    byAuthor = json.text("byAuthor"),
    translatedBy = json.text("translatedBy"),
    translatedFromBy = json.text("translatedFromBy"),
    holdsOneChapter = json.text("holdsOneChapter"),
    firstPublished = json.text("firstPublished"),
    originalFirstPublished = json.text("originalFirstPublished"),
    sourceEdition = json.text("sourceEdition"),
    sourceOnBookPage = json.text("sourceOnBookPage"),
    shareAlikeCredit = json.text("shareAlikeCredit"),
    credit = json.text("credit"),
    rights = json.text("rights"),
    rightsOfTranslation = json.text("rightsOfTranslation"),
    rightsOfOpenTranslation = licenceKinds.entries.associate { (name, kind) ->
        kind to json.getValue("rightsOfOpenTranslation").jsonObject.text(name)
    },
    madeThisFile = json.text("madeThisFile"),
    readItOn = json.text("readItOn"),
    contents = json.text("contents"),
    characters = json.text("characters"),
    lastLine = json.text("lastLine"),
)

private fun chapterOf(json: JsonObject) = BookChapterSource(
    place = json.text("place"),
    number = json.textOrNull("number")?.toInt(),
    title = json.text("title"),
    markdown = json.text("markdown"),
    layout = BookLayout.valueOf(json.text("layout").uppercase()),
    isCentredPoem = json.getValue("isCentredPoem").jsonPrimitive.boolean,
)

class BookFileCasesTest {
    private val cases = DataJson.parseToJsonElement(casesFile.readText()).jsonObject
    private val cover = byteArrayOf(1, 2, 3)

    private fun list(name: String): List<JsonObject> = (cases.getValue(name) as JsonArray).map { it.jsonObject }

    private fun epubOf(book: JsonObject): ByteArray {
        val chapters = book.getValue("chapters").jsonArray.map { chapterOf(it.jsonObject) }
        val plan = planBookFile(factsOf(book.getValue("facts").jsonObject), chapters, wordsOf(book.getValue("words").jsonObject))
        return Buffer().also { writeBookEpub(plan, cover.toByteString(), it) }.readByteArray()
    }

    /** Every file of a ZIP, read by Java's own reader, which checks each checksum. */
    private fun filesOf(zip: ByteArray): Map<String, ByteArray> = ZipInputStream(ByteArrayInputStream(zip)).use { input ->
        generateSequence { input.nextEntry }.associate { it.name to input.readBytes() }
    }

    @Test
    fun aSongAndAnAudioDramaKeepTheirNamesInABook() {
        val book = list("books").first()
        fun textOf(markdown: String, layout: BookLayout): String {
            val chapter = BookChapterSource("Chapter 1", 1, "", markdown, layout)
            val plan = planBookFile(factsOf(book.getValue("facts").jsonObject), listOf(chapter), wordsOf(book.getValue("words").jsonObject))
            val epub = Buffer().also { writeBookEpub(plan, cover.toByteString(), it) }.readByteArray()
            return filesOf(epub).values.joinToString("") { it.decodeToString() }
        }
        val song = textOf("**\\[Chorus\\]**\\\nKeep the light on.", BookLayout.POEM)
        assertTrue("<p><strong>Chorus</strong></p><p>Keep the light on.</p>" in song)
        val sound = textOf("**\\[Sound\\]** Three knocks.", BookLayout.PLAY)
        assertTrue("<strong>Sound</strong> Three knocks." in sound)
    }

    @Test
    fun theSameBookGivesTheSamePagesAsOnTheWebsite() {
        val inEveryBook = linesOf(cases.getValue("inEveryBook"))
        for (book in list("books")) {
            val files = filesOf(epubOf(book))
            val expected = inEveryBook + linesOf(book.getValue("expected"))
            assertEquals(book.text("name"), expected.keys + COVER, files.keys)
            assertArrayEquals(cover, files.getValue(COVER))
            for ((name, text) in expected) assertEquals("${book.text("name")}: $name", text, files.getValue(name).decodeToString())
        }
    }

    @Test
    fun theFileHasTheNameItHasOnTheWebsite() {
        for (case in list("fileNames")) {
            assertEquals(case.text("expected"), classicFileName(case.text("title"), case.textOrNull("chapterName"), "epub"))
        }
    }

    @Test
    fun aLongNameIsCutWhereThePhoneCanStillSaveIt() {
        // 200 bytes at most: a Chinese letter takes 3, an emoji 4.
        assertEquals("書".repeat(66) + ".epub", classicFileName("書".repeat(99), null, "epub"))
        assertEquals("\uD83D\uDD6F".repeat(50) + ".pdf", classicFileName("\uD83D\uDD6F".repeat(80), null, "pdf"))
        assertEquals("a".repeat(100) + ".pdf", classicFileName("a".repeat(300), null, "pdf"))
        // A Bengali letter is never cut from its vowel sign: together they take 6.
        assertEquals("ক" + "কি".repeat(32) + ".pdf", classicFileName("ক" + "কি".repeat(60), null, "pdf"))
    }

    @Test
    fun aSourceIsNamedWithItsSite() {
        for (case in list("sourceTitles")) {
            assertEquals(case.text("expected"), sourceTitleWithSite(case.text("title"), case.text("url")))
        }
    }

    @Test
    fun anEpubStartsWithItsTypeInPlainLettersAndNothingSaysWhenItWasDownloaded() {
        val epub = epubOf(list("books").first())
        // The rule of every e-reader: the type stands uncompressed at byte 30, after a 30-byte record (OCF 3.3, 4.3).
        assertEquals("mimetypeapplication/epub+zip", epub.copyOfRange(30, 58).decodeToString())
        val file = File.createTempFile("book", ".epub").apply { writeBytes(epub) }
        java.util.zip.ZipFile(file).use { zip ->
            assertEquals("mimetype", zip.entries().nextElement().name)
            val dates = zip.entries().asSequence().map { it.timeLocal.toString() }.toSet()
            assertEquals(setOf("2026-12-20T08:15:30"), dates)
        }
        file.delete()
    }
}
