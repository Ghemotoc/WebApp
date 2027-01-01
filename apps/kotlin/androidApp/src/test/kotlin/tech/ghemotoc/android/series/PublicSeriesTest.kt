/* The page of a series for its readers: what the button opens, and following (S1-E16-39; board B20). */
package tech.ghemotoc.android.series

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.search.FakeListDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.series.PublicSeriesContent
import tech.ghemotoc.ui.series.PublicSeriesLoader
import tech.ghemotoc.ui.series.PublicSeriesRepository
import tech.ghemotoc.ui.series.SeriesNotice
import tech.ghemotoc.ui.series.SeriesStep
import tech.ghemotoc.ui.series.opens
import tech.ghemotoc.ui.series.seriesRating
import tech.ghemotoc.ui.series.seriesStep

/** A book of the series with its [number]; [first] is its first chapter, or null. */
private fun book(number: Int, rating: String, first: String?): String {
    val code = first?.let { "\"$it\"" } ?: "null"
    return """{"storyId":"id-$number","slug":"book-$number","title":"Book $number","bookNumber":$number,
        "completionStatus":"ongoing","rating":"$rating","chapterCount":5,"firstChapterCode":$code}"""
}

/** The two books as the database sends them. */
private fun seriesJson(isMine: Boolean = false, firstOfOne: String? = "one-1"): String =
    """{"outcome":"ok","series":{"id":"s","slug":"slanic","name":"Under Slănic"},"writer":{"handle":"inkwolf"},
    "books":[${book(1, "16_plus", firstOfOne)},${book(2, "all_ages", "two-1")}],"isMine":$isMine,"inEveryBook":null}"""

private const val FINISHED = """{"shelf":"finished","place":null}"""
private const val UNREAD = """{"shelf":null,"place":null}"""

/** Stopped halfway through chapter 3. */
private const val STARTED = """{"shelf":"reading","place":{"chapter_code":"two-3","percent":40,"kind_number":3}}"""

class PublicSeriesTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private var series: String? = seriesJson()
    private var places = mapOf("book-1" to UNREAD, "book-2" to UNREAD)
    private var follows: String? = "false"
    private val database = FakeListDatabase { question ->
        when (question.name) {
            "public_series" -> series
            "story_library_state" -> places[question["story_slug"]]
            "series_follow_state" -> "false"
            "follow_series" -> follows?.let { """{"following":${question["should_follow"]}}""" }
            else -> null
        }
    }

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = PublicSeriesLoader(scope, signIn, PublicSeriesRepository(database), "slanic")

    private val PublicSeriesLoader.shown: PublicSeriesContent
        get() = assertIs<ScreenState.Ready<PublicSeriesContent>>(loader.state.value).value

    @Test
    fun `a new reader starts with the first book`() {
        val step = assertIs<SeriesStep.Start>(seriesStep(open().shown))
        assertEquals("one-1", step.opens)
    }

    @Test
    fun `a book without a chapter to read is passed over`() {
        series = seriesJson(firstOfOne = null)
        assertEquals("two-1", assertIs<SeriesStep.Start>(seriesStep(open().shown)).opens)
    }

    @Test
    fun `a reader goes on where they stopped`() {
        places = mapOf("book-1" to FINISHED, "book-2" to STARTED)
        val step = assertIs<SeriesStep.Continue>(seriesStep(open().shown))
        assertEquals(2, step.book.bookNumber)
        assertEquals("two-3", step.opens)
    }

    @Test
    fun `with book 1 finished the next book starts, and with every book finished the first opens again`() {
        places = mapOf("book-1" to FINISHED, "book-2" to UNREAD)
        assertEquals("two-1", assertIs<SeriesStep.Start>(seriesStep(open().shown)).opens)
        places = mapOf("book-1" to FINISHED, "book-2" to FINISHED)
        assertEquals("one-1", assertIs<SeriesStep.ReadAgain>(seriesStep(open().shown)).opens)
    }

    @Test
    fun `a writer has no button and no Follow on their own series`() {
        series = seriesJson(isMine = true)
        val content = open().shown
        assertNull(seriesStep(content))
        assertNull(content.isFollowing)
    }

    @Test
    fun `the series takes the oldest rating of its books`() {
        assertEquals("16_plus", seriesRating(open().shown.answer.books))
    }

    @Test
    fun `a visitor reads the series alone and has no Follow`() {
        signIn.value = SignInState.SignedOut
        val content = open().shown
        assertNull(content.isFollowing)
        assertEquals("one-1", seriesStep(content)?.opens)
        assertEquals(listOf("public_series"), database.questions.map { it.name })
    }

    @Test
    fun `a hidden series says it isn't here`() {
        series = """{"outcome":"not_found"}"""
        assertEquals(DataProblem.NotFound, assertIs<ScreenState.Problem>(open().loader.state.value).problem)
    }

    @Test
    fun `a lost reading place is a problem, never a fresh start`() {
        places = mapOf("book-1" to UNREAD)
        assertIs<ScreenState.Problem>(open().loader.state.value)
    }

    @Test
    fun `a member follows the series, and a follow that isn't saved says so`() {
        val page = open()
        page.follow(true)
        assertEquals(true, page.shown.isFollowing)
        follows = null
        page.follow(false)
        assertEquals(true, page.shown.isFollowing)
        assertEquals(SeriesNotice.NotSaved, page.notice.value)
    }
}
