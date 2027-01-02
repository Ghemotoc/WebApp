/*
 * Opening a chapter, saving the place in it, the like and the question in front of it (APPS-HUB-3).
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.reader

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.story.FakeStoryDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.ScreenState
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.reader.ChapterLike
import tech.ghemotoc.ui.reader.NextBook
import tech.ghemotoc.ui.reader.ReadChapters
import tech.ghemotoc.ui.reader.ReaderAddress
import tech.ghemotoc.ui.reader.ReaderContent
import tech.ghemotoc.ui.reader.ReaderDoor
import tech.ghemotoc.ui.reader.ReaderLoader
import tech.ghemotoc.ui.reader.ReaderNotice
import tech.ghemotoc.ui.reader.ReaderRepository
import tech.ghemotoc.ui.reader.doorOf
import tech.ghemotoc.ui.story.GateQuestion
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers

/** A chapter as the database sends it; [more] adds or replaces fields. */
private fun chapterJson(body: String? = "\"The lamp went out.\"", more: String = ""): String =
    """{"story":{"slug":"salt","title":"The Salt Mine Choir","language_code":"en",
    "writer":{"display_name":"inkwolf","handle":"inkwolf"}},
    "id":"id-2","code":"c-2","title":"The lamp room","number":2,"total":5,"previous_code":"c-1","next_code":"c-3",
    "minutes_to_read":9,"needs_sign_in":false,"is_teaser":false,"text_continues":false,"body":$body$more}"""

class ReaderLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val readChapters = ReadChapters()
    private val database = FakeStoryDatabase().apply {
        answers["get_chapter"] = chapterJson()
        answers["chapter_like_state"] = """{"liked":false,"like_count":214}"""
        answers["my_place_in_chapter"] = """{"percent":40}"""
        answers["like_chapter"] = """{"liked":true,"like_count":215}"""
        answers["save_reading_position"] = "{}"
        answers["record_chapter_read"] = "true"
    }

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = ReaderLoader(
        scope,
        signIn,
        ReaderAddress("salt", "c-2", "phone"),
        ReaderRepository(database),
        StoryPageRepository(database, VisitAnswers()),
        readChapters,
    )

    private val ReaderLoader.shown: ReaderContent.Chapter get() = assertIs(assertNotNull(loader.page))

    /** The percents sent to the database, in order. */
    private val savedPercents: List<String>
        get() = database.asked.filter { it.first == "save_reading_position" }.map { "${it.second?.get("read_percent")}" }

    @Test
    fun `a member's chapter opens with its text, likes and saved place`() {
        val chapter = open().shown
        assertEquals(1, chapter.parts.size)
        assertEquals(ChapterLike(liked = false, likeCount = 214), chapter.like)
        assertEquals(40.0, chapter.savedPercent)
    }

    @Test
    fun `a visitor reads without a like, a place or a counted read`() {
        signIn.value = SignInState.SignedOut
        val chapter = open().shown
        assertNull(chapter.like)
        assertNull(chapter.savedPercent)
        assertEquals(listOf("get_chapter"), database.askedNames)
    }

    @Test
    fun `the text still opens when the like and the place can't be read`() {
        database.problems["chapter_like_state"] = DataProblem.ServerError
        database.problems["my_place_in_chapter"] = DataProblem.Offline
        val chapter = open().shown
        assertEquals(ReaderDoor.OPEN, doorOf(chapter.answer))
        assertNull(chapter.like)
    }

    @Test
    fun `opening a chapter twice counts one read`() {
        open()
        open()
        assertEquals(1, database.askedNames.count { it == "record_chapter_read" })
    }

    @Test
    fun `leaving saves the place once, as a whole number`() {
        val reader = open()
        reader.movedTo(61.6)
        reader.leaving()
        reader.leaving()
        assertEquals(listOf("62"), savedPercents)
    }

    @Test
    fun `leaving without moving keeps the place saved before`() {
        open().leaving()
        assertEquals(emptyList(), savedPercents)
    }

    @Test
    fun `a place that couldn't be saved is sent again on the next leave`() {
        val reader = open()
        reader.movedTo(50.0)
        database.problems["save_reading_position"] = DataProblem.Offline
        reader.leaving()
        database.problems.clear()
        reader.leaving()
        assertEquals(listOf("50", "50"), savedPercents)
    }

    @Test
    fun `a like changes the button once it is saved`() {
        val reader = open()
        reader.like(true)
        assertEquals(ChapterLike(liked = true, likeCount = 215), reader.shown.like)
        assertNull(reader.notice.value)
    }

    @Test
    fun `a like that fails keeps the button and says so`() {
        val reader = open()
        database.problems["like_chapter"] = DataProblem.Offline
        reader.like(true)
        assertEquals(false, reader.shown.like?.liked)
        assertEquals(ReaderNotice.LikeNotSaved, reader.notice.value)
        database.problems["like_chapter"] = DataProblem.NotAllowed
        reader.like(true)
        assertEquals(ReaderNotice.LikeNotAllowed, reader.notice.value)
    }

    @Test
    fun `a work for adults asks first and counts no read`() {
        database.answers["get_chapter"] = chapterJson(body = null, more = ""","mature_gate":"answer"""")
        val reader = open()
        assertEquals(GateQuestion.ANSWER, reader.questionFor(reader.shown.answer))
        assertFalse("record_chapter_read" in database.askedNames)
    }

    @Test
    fun `after a member's answer the text opens`() {
        database.answers["get_chapter"] = chapterJson(body = null, more = ""","mature_gate":"answer"""")
        val reader = open()
        database.answers["get_chapter"] = chapterJson()
        reader.answerGate(acceptance = null)
        assertEquals(ReaderDoor.OPEN, doorOf(reader.shown.answer))
        assertEquals(1, database.askedNames.count { it == "record_chapter_read" })
    }

    @Test
    fun `a visitor whose answer opens nothing is asked to log in, not asked again`() {
        signIn.value = SignInState.SignedOut
        database.answers["get_chapter"] = chapterJson(body = null, more = ""","mature_gate":"answer"""")
        val reader = open()
        reader.answerGate(acceptance = null)
        assertEquals(GateQuestion.LOG_IN, reader.questionFor(reader.shown.answer))
    }

    @Test
    fun `a chapter that isn't there is a problem, not an empty page`() {
        database.answers["get_chapter"] = "null"
        val state = open().loader.state.value
        assertEquals(DataProblem.NotFound, assertIs<ScreenState.Problem>(state).problem)
    }

    @Test
    fun `a chapter closed in the reader's country says so`() {
        database.answers["get_chapter"] = "null"
        database.answers["story_unavailable_here"] = "true"
        assertEquals(ScreenState.Ready(ReaderContent.NotInThisCountry), open().loader.state.value)
    }

    @Test
    fun `a chapter that the apps don't show says so, and keeps nothing of the story`() {
        database.answers["get_chapter"] = "null"
        database.answers["story_is_closed_in_app"] = "true"
        assertEquals(ScreenState.Problem(DataProblem.NotInTheApp), open().loader.state.value)
    }

    @Test
    fun `a chapter that waits for the country can be tried again`() {
        database.answers["get_chapter"] = "null"
        database.answers["story_needs_country"] = "true"
        assertEquals(DataProblem.ServerError, assertIs<ScreenState.Problem>(open().loader.state.value).problem)
    }

    @Test
    fun `a chapter without text or a question has nothing to open`() {
        database.answers["get_chapter"] = chapterJson(body = null)
        assertEquals(ReaderDoor.NO_TEXT, doorOf(open().shown.answer))
    }

    @Test
    fun `a chapter for members only asks a visitor to log in, and opens once they have`() {
        signIn.value = SignInState.SignedOut
        listOf("log_in", "check_log_in").forEach { gate ->
            database.answers["get_chapter"] = chapterJson(body = null, more = ""","adult_gate":"$gate","needs_adult_answer":false""")
            assertEquals(ReaderDoor.LOG_IN, doorOf(open().shown.answer))
        }
        val reader = open()
        database.answers["get_chapter"] = chapterJson()
        signIn.value = SignInState.SignedIn
        assertEquals(ReaderDoor.OPEN, doorOf(reader.shown.answer))
    }

    @Test
    fun `the age question alone still asks a visitor`() {
        signIn.value = SignInState.SignedOut
        database.answers["get_chapter"] = chapterJson(body = null, more = ""","adult_gate":"answer","needs_adult_answer":true""")
        val reader = open()
        assertEquals(ReaderDoor.GATE, doorOf(reader.shown.answer))
        assertEquals(GateQuestion.ANSWER, reader.questionFor(reader.shown.answer))
    }

    @Test
    fun `a chapter the language doesn't have points at the original`() {
        database.answers["get_chapter"] =
            """{"missing_translation":true,"story":{"slug":"salt-en","title":"The Salt Mine Choir","language_code":"en",
            "writer":{"display_name":"inkwolf","handle":"inkwolf"}},"number":4,"total":5,"translated_through":3,
            "original":{"slug":"salt","language_code":"ro","code":"c-4","title":"Patru"}}"""
        val page = assertIs<ReaderContent.NotTranslated>(open().loader.page)
        assertEquals("c-4", page.answer.original.code)
    }

    /** The last chapter of a finished book in a series. */
    private fun finishABook() {
        database.answers["get_chapter"] = chapterJson(more = ""","number":5,"last_chapter_number":5,"next_code":null""")
        database.answers["story_series_line"] = """{"seriesSlug":"salt-mine","seriesName":"Salt Mine","bookNumber":1}"""
        database.answers["public_series"] = """{"outcome":"ok","series":{"name":"Salt Mine"},"books":[
            {"storyId":"1","slug":"salt","title":"The Salt Mine Choir","bookNumber":1,"firstChapterCode":"c-1"},
            {"storyId":"2","slug":"lift","title":"The Lift Goes Down","bookNumber":2,"firstChapterCode":"l-1"}]}"""
    }

    @Test
    fun `the end of a finished book offers the next one of its series, to members and visitors`() {
        finishABook()
        val next = NextBook("lift", "The Lift Goes Down", 2, isCompleted = false, seriesName = "Salt Mine", firstChapterCode = "l-1")
        assertEquals(next, open().shown.nextBook)
        signIn.value = SignInState.SignedOut
        assertEquals(next, open().shown.nextBook)
    }

    @Test
    fun `a chapter in the middle of a book asks for no series`() {
        finishABook()
        database.answers["get_chapter"] = chapterJson()
        assertNull(open().shown.nextBook)
        assertFalse("story_series_line" in database.askedNames)
    }

    @Test
    fun `the last chapter still opens when the series can't be read`() {
        finishABook()
        database.problems["public_series"] = DataProblem.Offline
        val chapter = open().shown
        assertEquals(ReaderDoor.OPEN, doorOf(chapter.answer))
        assertNull(chapter.nextBook)
    }

    @Test
    fun `a story in no series offers no next book`() {
        finishABook()
        database.answers["story_series_line"] = "null"
        assertNull(open().shown.nextBook)
        assertFalse("public_series" in database.askedNames)
    }

    /** The last chapter of a finished story, with the reader's shelf. */
    private fun atTheEnd(shelf: String) {
        database.answers["get_chapter"] = chapterJson(more = ""","next_code":null,"last_chapter_number":2""")
        database.answers["story_library_state"] = """{"shelf":"$shelf","place":null,"thanks_sent":false}"""
        database.answers["send_finished_thanks"] = """{"outcome":"ok"}"""
        database.answers["story_series_line"] = "null"
    }

    @Test
    fun `a finished reader can thank the writer after the last chapter`() {
        atTheEnd("finished")
        val loader = open()
        assertEquals(false, loader.shown.thanks?.isSent)
        loader.thank()
        assertEquals(true, loader.shown.thanks?.isSent)
    }

    @Test
    fun `no thanks is offered while the story is not on the Finished shelf`() {
        atTheEnd("reading")
        assertNull(open().shown.thanks)
    }
}
