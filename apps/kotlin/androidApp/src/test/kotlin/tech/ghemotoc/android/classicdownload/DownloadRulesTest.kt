/*
 * What the Download window decides from the reader's choices and the maker's answer (S1-E16-32).
 * Who calls it: the Android unit tests.
 */
package tech.ghemotoc.android.classicdownload

import androidx.compose.runtime.saveable.SaverScope
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import okio.Path.Companion.toPath
import tech.ghemotoc.android.story.storyPage
import tech.ghemotoc.android.story.withChapter
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.bookfile.BookFile
import tech.ghemotoc.ui.bookfile.BookFormat
import tech.ghemotoc.ui.bookfile.ClassicBookChoice
import tech.ghemotoc.ui.bookfile.ClassicBookResult
import tech.ghemotoc.ui.bookfile.pdf.NoPdfReason
import tech.ghemotoc.ui.classicdownload.DownloadFault
import tech.ghemotoc.ui.classicdownload.DownloadPhase
import tech.ghemotoc.ui.classicdownload.DownloadPhaseSaver
import tech.ghemotoc.ui.classicdownload.DownloadPicksSaver
import tech.ghemotoc.ui.classicdownload.chaptersMatching
import tech.ghemotoc.ui.classicdownload.countReadOut
import tech.ghemotoc.ui.classicdownload.firstPicks
import tech.ghemotoc.ui.classicdownload.phaseAfter
import tech.ghemotoc.ui.story.publishedChapters

class DownloadRulesTest {
    private val chapters = storyPage().publishedChapters
    private val file = BookFile("Les Miserables.epub", "/cache/books/Les Miserables.epub".toPath(), BookFormat.EPUB)

    /** Kept in the phone's memory and read back. */
    private fun <T : Any> androidx.compose.runtime.saveable.Saver<T, Any>.afterATurn(value: T): T? =
        with(this) { SaverScope { true }.save(value) }?.let(::restore)

    @Test
    fun `the window opens on the whole book`() {
        val picks = firstPicks(chapters, currentChapter = "c-3", BookFormat.entries)
        assertEquals(ClassicBookChoice(chapterCode = null, BookFormat.EPUB), picks.choice)
    }

    @Test
    fun `one chapter starts at the chapter being read, else at the first`() {
        assertEquals("c-3", firstPicks(chapters, "c-3", BookFormat.entries).copy(isWholeBook = false).choice.chapterCode)
        assertEquals("c-1", firstPicks(chapters, null, BookFormat.entries).chapterCode)
        assertEquals("c-1", firstPicks(chapters, "gone", BookFormat.entries).chapterCode)
    }

    @Test
    fun `a finished file waits to be opened`() {
        assertEquals(DownloadPhase.Ready(file), phaseAfter(ClassicBookResult.Made(file), isWholeBook = true, arrived = 5))
    }

    @Test
    fun `a phone that is offline from the start says there is no connection`() {
        val stopped = ClassicBookResult.StoppedAt(1, DataProblem.Offline)
        assertEquals(DownloadPhase.Failed(DownloadFault.NoConnection), phaseAfter(stopped, isWholeBook = true, arrived = 0))
    }

    @Test
    fun `a whole book that stops names the chapter, and one chapter doesn't`() {
        val stopped = ClassicBookResult.StoppedAt(4, DataProblem.Offline)
        assertEquals(DownloadPhase.Failed(DownloadFault.StoppedAt(4)), phaseAfter(stopped, isWholeBook = true, arrived = 3))
        val one = ClassicBookResult.StoppedAt(1, DataProblem.ServerError)
        assertEquals(DownloadPhase.Failed(DownloadFault.NotMade(isConnection = true)), phaseAfter(one, isWholeBook = false, arrived = 0))
    }

    @Test
    fun `a book a PDF can't hold says why`() {
        val refused = ClassicBookResult.NoPdf(NoPdfReason.LENGTH)
        assertEquals(DownloadPhase.Failed(DownloadFault.NoPdf(NoPdfReason.LENGTH)), phaseAfter(refused, isWholeBook = true, arrived = 5))
    }

    @Test
    fun `a book that was taken back says so`() {
        assertEquals(DownloadPhase.Failed(DownloadFault.Unavailable), phaseAfter(ClassicBookResult.Unavailable, isWholeBook = true, arrived = 2))
    }

    @Test
    fun `a screen reader hears ten counts in a long book`() {
        assertNull(countReadOut(36, total = 365))
        assertEquals(37, countReadOut(37, total = 365))
        assertEquals(37, countReadOut(72, total = 365))
        assertEquals(365, countReadOut(365, total = 365))
        assertEquals(10, (0..365).mapNotNull { countReadOut(it, total = 365) }.distinct().size)
        assertEquals(listOf(1, 2, 3), (0..3).mapNotNull { countReadOut(it, total = 3) })
    }

    @Test
    fun `a number finds that chapter first`() {
        val many = (1..21).map { chapters.first().copy(code = "c-$it", number = it, title = "Part") }
        assertEquals(listOf("c-2", "c-20", "c-21"), chaptersMatching(many, " 2 ", emptyMap()).map { it.code })
        assertEquals(listOf("c-1", "c-10"), chaptersMatching(many, "1", emptyMap()).take(2).map { it.code })
    }

    @Test
    fun `a name is found without capitals and accents, and a prologue by what it is`() {
        val story = storyPage()
            .withChapter(2) { it.copy(title = "Évêque Myriel") }
            .withChapter(1) { it.copy(title = "", kind = "prologue") }
        val kinds = mapOf("prologue" to "Prologue")
        assertEquals(listOf("c-2"), chaptersMatching(story.chapters, "eveque", kinds).map { it.code })
        assertEquals(listOf("c-1"), chaptersMatching(story.chapters, "PROLOGUE", kinds).map { it.code })
        assertEquals(emptyList(), chaptersMatching(story.chapters, "Javert", kinds))
        assertEquals(story.chapters, chaptersMatching(story.chapters, "  ", kinds))
    }

    @Test
    fun `a turn of the phone keeps the choices and the finished file, and starts unfinished work again`() {
        val picks = firstPicks(chapters, "c-3", BookFormat.entries).copy(isWholeBook = false)
        assertEquals(picks, DownloadPicksSaver.afterATurn(picks))
        assertEquals(DownloadPhase.Ready(file), DownloadPhaseSaver.afterATurn(DownloadPhase.Ready(file)))
        assertEquals(DownloadPhase.Making, DownloadPhaseSaver.afterATurn(DownloadPhase.Making))
        assertEquals(DownloadPhase.Choosing, DownloadPhaseSaver.afterATurn(DownloadPhase.Failed(DownloadFault.NoConnection)))
    }
}
