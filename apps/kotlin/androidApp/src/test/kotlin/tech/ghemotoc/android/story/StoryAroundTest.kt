/*
 * What stands around a story and "Thank the writer" (S1-E16-107), against a stand-in database.
 * Unconfined runs each call at once, so a test reads the state straight after an action.
 */
package tech.ghemotoc.android.story

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.story.StoryNotice
import tech.ghemotoc.ui.story.StoryPageLoader
import tech.ghemotoc.ui.story.StoryPageRepository
import tech.ghemotoc.ui.story.VisitAnswers
import tech.ghemotoc.ui.stories.StoryListKind

class StoryAroundTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeStoryDatabase().apply {
        answers["story_tag_ranks"] = """[
            {"tag_name":"choir","tag_rank":3,"stories_in_tag":12,"is_picked":false,"is_badge":true},
            {"tag_name":"salt","tag_rank":1,"stories_in_tag":9,"is_picked":false,"is_badge":true},
            {"tag_name":"tiny","tag_rank":null,"stories_in_tag":null,"is_picked":false,"is_badge":false}]"""
        answers["story_rank_place"] = """{"place":7,"category_slug":"fiction"}"""
        answers["story_list_links"] = """[
            {"category_slug":"fiction","genre_slug":null,"mood_slug":"dark"},
            {"category_slug":"fiction","genre_slug":"fiction","mood_slug":"dark"}]"""
        answers["more_by_writer"] = """{"stories":[]}"""
        answers["stories_like_this"] = """{"stories":[]}"""
        answers["send_finished_thanks"] = """{"outcome":"ok"}"""
        answers["story_library_state"] = """{"shelf":"finished","place":null,"thanks_sent":false}"""
    }

    @AfterTest
    fun stop() = scope.cancel()

    private fun open() = StoryPageLoader(
        scope,
        MutableStateFlow(SignInState.SignedIn),
        StoryPageRepository(database, VisitAnswers()),
        storySlug = "salt",
    )

    @Test
    fun `the ranks show best first and a list that only repeats a shorter one is left out`() {
        val page = open()
        page.readAround()
        val around = page.around.value
        assertEquals(listOf("salt", "choir"), around.tagRanks.map { it.tagName })
        assertEquals(7, around.categoryPlace?.place)
        assertEquals(listOf("dark"), around.links.map { it.moodSlug })
        assertEquals(StoryListKind.Category, around.links.single().listKind)
    }

    @Test
    fun `a part that cannot be read is left out and the rest still shows`() {
        database.problems["story_tag_ranks"] = DataProblem.Offline
        val page = open()
        page.readAround()
        assertTrue(page.around.value.tagRanks.isEmpty())
        assertEquals(7, page.around.value.categoryPlace?.place)
    }

    @Test
    fun `what stands around a story is read once`() {
        val page = open()
        page.readAround()
        page.readAround()
        assertEquals(1, database.askedNames.count { it == "story_tag_ranks" })
    }

    @Test
    fun `thanking the writer shows as sent`() {
        val page = open()
        page.thank()
        assertEquals(true, page.loader.page?.library?.thanksSent)
    }

    @Test
    fun `an account that cannot take part yet is told so`() {
        database.answers["send_finished_thanks"] = """{"outcome":"not_active"}"""
        val page = open()
        page.thank()
        assertEquals(StoryNotice.ThanksNotActive, page.notice.value)
        assertEquals(false, page.loader.page?.library?.thanksSent)
    }

    @Test
    fun `a list keeps its mood when the app comes back to it`() {
        val route = AppRoute.StoryList(StoryListKind.Category, "fiction", mood = "dark")
        assertEquals(route, AppRoute.fromKey(route.key))
    }
}
