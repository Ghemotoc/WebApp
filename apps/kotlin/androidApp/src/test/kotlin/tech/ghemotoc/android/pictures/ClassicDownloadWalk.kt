/*
 * Downloads a classic the way the Download dialog does, from the first chapter to the finished file
 * (S1-E16-32), and saves its cover beside the other pictures.
 * Who calls it: ScreenPicturesTest, in its one test (the reason is written there).
 * What it calls next: rememberClassicBookMaker() over prepared answers.
 */
package tech.ghemotoc.android.pictures

import android.app.Activity
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.Modifier
import java.io.File
import java.util.zip.ZipFile
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import org.robolectric.Robolectric
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import tech.ghemotoc.android.story.FakeStoryDatabase
import tech.ghemotoc.android.story.storyPageJson
import tech.ghemotoc.core.api.ClassicDownloadAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.data.ClassicDownloadRepository
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.bookfile.BookFile
import tech.ghemotoc.ui.bookfile.BookFormat
import tech.ghemotoc.ui.bookfile.ClassicBookChoice
import tech.ghemotoc.ui.bookfile.ClassicBookMaker
import tech.ghemotoc.ui.bookfile.ClassicBookResult
import tech.ghemotoc.ui.bookfile.rememberClassicBookMaker
import tech.ghemotoc.ui.platform.BookWindows
import tech.ghemotoc.ui.platform.rememberBookWindows
import tech.ghemotoc.ui.theme.GhemotocTheme

private const val TITLE_PAGE = "OEBPS/title.xhtml"
private const val PUBLISHER_PAGE = "OEBPS/publisher.xhtml"
private const val PACKAGE_FILE = "OEBPS/content.opf"
private const val COVER_FILE = "OEBPS/images/cover.jpg"

/** How long the phone gets to make one small file, in tries of PAUSE milliseconds. */
private const val LONGEST = 200
private const val PAUSE = 50L

private val wholeBook = ClassicBookChoice(chapterCode = null, BookFormat.EPUB)

private val classic: StoryPageAnswer = DataJson.decodeFromString(
    StoryPageAnswer.serializer(),
    storyPageJson(
        ""","title":"Les Misérables","writer":{"display_name":"ghemotoc","handle":"ghemotoc","bio":"",
            "classic_author":{"name":"Victor Hugo"}}""",
    ),
)

/** What classic_download() answers; [more] replaces fields. */
private fun factsJson(version: String = "v1", pageText: String = "free_source", author: String = "Victor Hugo", isCollection: Boolean = false) =
    """{"version":"$version","page_text":"$pageText","source_title":"Les Misérables",
        "source_url":"https://en.wikisource.org/wiki/Les_Mis%C3%A9rables","licence_name":null,"licence_url":null,
        "author":{"name":"$author","is_collection":$isCollection},"is_translation":true,"original_language":"fr",
        "translator_name":"Isabel Hapgood","first_published_year":1862}"""

private fun chapterJson(body: String) =
    """{"story":{"slug":"salt","title":"Les Misérables","language_code":"en","writer":{"display_name":"ghemotoc","handle":"ghemotoc"}},
        "id":"c-1","code":"c-1","title":"A Just Man","number":1,"kind":"chapter","kind_number":1,"total":5,"minutes_to_read":1,
        "published_at":"2026-12-11T10:00:00+00:00","needs_sign_in":false,"is_teaser":false,"text_continues":false,"body":"$body"}"""

/** Every way a download can end. */
internal fun walkThroughADownload() {
    val database = FakeStoryDatabase()
    database.answers["classic_download"] = factsJson()
    database.answers["get_chapter"] = chapterJson("In 1815, M. Myriel was **Bishop** of D.")
    RuntimeEnvironment.setQualifiers("en-${Device.Phone.qualifiers}")
    val app = Robolectric.buildActivity(ComponentActivity::class.java).setup()
    lateinit var maker: ClassicBookMaker
    lateinit var windows: BookWindows
    app.get().setContent {
        GhemotocTheme {
            // A screen with something on it: an empty one is never drawn, and neither is the cover.
            Box(Modifier.fillMaxSize()) {
                maker = rememberClassicBookMaker(classic, ClassicDownloadRepository(database))
                windows = rememberBookWindows(onSaved = { })
            }
        }
    }
    letItSettle()
    OpenApp(app).measureParts()

    anotherAppCanReadIt(app.get(), windows, wholeBookIsMade(maker))
    oneChapterIsMade(maker)
    aBookWithoutAnAuthorSaysSo(maker, database)
    aBookThatMayNotGoOnStops(maker, database)
    app.pause().stop().destroy()
}

private fun wholeBookIsMade(maker: ClassicBookMaker): BookFile {
    val arrived = mutableListOf<Int>()
    val file = assertIs<ClassicBookResult.Made>(maker.makeNow(wholeBook, arrived::add)).file
    assertEquals((1..5).toList(), arrived)
    assertEquals("Les Miserables.epub", file.name)
    assertEquals(listOf(file.path.name), file.path.toFile().parentFile.list()?.toList(), "Half a file was left behind")

    val pages = listOf(TITLE_PAGE, PUBLISHER_PAGE).joinToString("\n") { file.path.toFile().textOf(it) }
    listOf("by Victor Hugo", "Translated from French by Isabel Hapgood", "1862", "/s/salt").forEach { words ->
        assertTrue(words in pages, "\"$words\" is missing in $pages")
    }
    assertTrue(Regex("%\\d").containsMatchIn(pages).not(), "A blank was left open: $pages")

    // The cover is the whole picture, not an empty sheet: a person looks at it in the folder.
    val cover = ZipFile(file.path.toFile()).use { it.getInputStream(it.getEntry(COVER_FILE)).readBytes() }
    File("build/screen-pictures/book-cover.jpg").apply { parentFile.mkdirs() }.writeBytes(cover)
    val picture = BitmapFactory.decodeByteArray(cover, 0, cover.size)
    assertEquals(1200 to 1800, picture.width to picture.height)
    val colors = (0 until picture.height step 50).flatMap { y -> (0 until picture.width step 50).map { x -> picture.getPixel(x, y) } }
    assertTrue(colors.toSet().size > 2, "The cover is one plain color")
    return file
}

/** Open hands the reading app this one file, and Save asks where to keep it under its own name. */
private fun anotherAppCanReadIt(screen: ComponentActivity, windows: BookWindows, file: BookFile) {
    assertTrue(windows.open(file))
    val opening = shadowOf(screen).nextStartedActivity
    assertEquals(Intent.ACTION_VIEW to "application/epub+zip", opening.action to opening.type)
    assertTrue(opening.flags and Intent.FLAG_GRANT_READ_URI_PERMISSION != 0, "The other app may not read the file")
    val lent = checkNotNull(screen.contentResolver.openInputStream(checkNotNull(opening.data))).use { it.readBytes() }
    assertContentEquals(file.path.toFile().readBytes(), lent)

    windows.save(file)
    val saving = shadowOf(screen).nextStartedActivityForResult.intent
    assertEquals(Intent.ACTION_CREATE_DOCUMENT to file.name, saving.action to saving.getStringExtra(Intent.EXTRA_TITLE))

    // The reader picks a place, and the book stands there.
    val place = File(screen.cacheDir, "picked.epub").apply { createNewFile() }
    shadowOf(screen).receiveResult(saving, Activity.RESULT_OK, Intent().setData(Uri.fromFile(place)))
    letItSettle()
    Thread.sleep(PAUSE * 10)
    assertContentEquals(file.path.toFile().readBytes(), place.readBytes())
}

private fun oneChapterIsMade(maker: ClassicBookMaker) {
    val file = assertIs<ClassicBookResult.Made>(maker.makeNow(ClassicBookChoice("c-1", BookFormat.EPUB))).file
    assertEquals("Les Miserables, Chapter 1.epub", file.name)
    assertTrue("/s/salt/c-1" in file.path.toFile().textOf(PACKAGE_FILE), "The file isn't named after its chapter")
    assertTrue("This file holds one chapter: Chapter 1" in file.path.toFile().textOf(PUBLISHER_PAGE))
}

private fun aBookWithoutAnAuthorSaysSo(maker: ClassicBookMaker, database: FakeStoryDatabase) {
    database.answers["classic_download"] = factsJson(author = "Unknown author", isCollection = true)
    val file = assertIs<ClassicBookResult.Made>(maker.makeNow(wholeBook)).file
    val page = file.path.toFile().textOf(PUBLISHER_PAGE)
    assertTrue("by an unknown author" in page, page)
}

private fun aBookThatMayNotGoOnStops(maker: ClassicBookMaker, database: FakeStoryDatabase) {
    // The text changed while its chapters were on their way.
    database.answers["classic_download"] = factsJson(version = "v2")
    assertEquals(ClassicBookResult.Unavailable, maker.makeNow(wholeBook))
    // The book was taken back.
    database.answers["classic_download"] = "null"
    assertEquals(ClassicBookResult.Unavailable, maker.makeNow(wholeBook))
    // Its text names the source that only the site may name.
    database.answers["classic_download"] = factsJson(pageText = "unnamed")
    database.answers["get_chapter"] = chapterJson("Produced by Project  Gutenberg volunteers.")
    assertEquals(ClassicBookResult.Unavailable, maker.makeNow(wholeBook))
    // A chapter that doesn't come.
    database.problems["get_chapter"] = DataProblem.NotFound
    assertEquals(ClassicBookResult.StoppedAt(1, DataProblem.NotFound), maker.makeNow(wholeBook))
}

/** Makes the file and waits for it, moving the app's clock along. */
private fun ClassicBookMaker.makeNow(choice: ClassicBookChoice, onArrived: (Int) -> Unit = {}): ClassicBookResult {
    val first = DataJson.decodeFromString(ClassicDownloadAnswer.serializer(), factsJson())
    val work = CoroutineScope(Job() + Dispatchers.Main).async { make(first, choice, onArrived) }
    var triesLeft = LONGEST
    while (!work.isCompleted && triesLeft-- > 0) {
        letItSettle()
        Thread.sleep(PAUSE)
    }
    return work.getCompleted()
}

/** One page of the file as text. */
private fun File.textOf(page: String): String = ZipFile(this).use { book ->
    val entry = checkNotNull(book.getEntry(page)) { "No $page; there are ${book.entries().toList().map { it.name }}" }
    book.getInputStream(entry).reader().readText()
}
