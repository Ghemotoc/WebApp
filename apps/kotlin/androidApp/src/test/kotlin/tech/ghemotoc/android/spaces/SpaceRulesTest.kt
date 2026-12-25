/* The way into a space, its rules, and joining and leaving (S1-E16-24). */
package tech.ghemotoc.android.spaces

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.forums.ForumRepository
import tech.ghemotoc.ui.spaces.SpaceAnswer
import tech.ghemotoc.ui.spaces.SpaceEntry
import tech.ghemotoc.ui.spaces.SpaceLoader
import tech.ghemotoc.ui.spaces.SpaceProblem
import tech.ghemotoc.ui.spaces.SpaceRefusal
import tech.ghemotoc.ui.spaces.SpaceRepository
import tech.ghemotoc.ui.spaces.SpaceViewer
import tech.ghemotoc.ui.spaces.rulesOf
import tech.ghemotoc.ui.spaces.spaceEntry
import tech.ghemotoc.ui.spaces.spaceProblemFor

private fun space(viewer: SpaceViewer = SpaceViewer(), rules: String? = null) =
    SpaceAnswer(id = "s", slug = "magic", name = "Magic", forumSlug = "space-magic", rules = rules, viewer = viewer)

private fun spaceJson(membership: String) =
    """{"id":"s","slug":"magic","name":"Magic","forum_slug":"space-magic","viewer":{"membership":$membership,"can_join":true}}"""

class SpaceRulesTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "space_page" to spaceJson("null"),
            "space_moderators" to "[]",
            "forum_thread_list" to """{"threads":[],"total":0}""",
            "join_space" to """{"status":"pending"}""",
            "leave_space" to "{}",
        ),
    )

    private fun loader() = SpaceLoader(
        scope,
        MutableStateFlow(SignInState.SignedIn),
        SpaceRepository(database),
        ForumRepository(database, "en"),
        "magic",
    )

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `each reader gets their own way in`() {
        fun entry(viewer: SpaceViewer, isMember: Boolean = true) = spaceEntry(space(viewer), isMember)
        assertEquals(SpaceEntry.LogIn, entry(SpaceViewer(canRead = true), isMember = false))
        assertEquals(SpaceEntry.None, entry(SpaceViewer(membership = "moderator")))
        assertEquals(SpaceEntry.Waiting, entry(SpaceViewer(membership = "pending")))
        assertEquals(SpaceEntry.Join, entry(SpaceViewer(canJoin = true)))
        assertEquals(SpaceEntry.Blocked, entry(SpaceViewer(isBlocked = true)))
        // Someone of another age group reads, and no Join button promises more.
        assertEquals(SpaceEntry.OtherAgeGroup, entry(SpaceViewer(canRead = true)))
    }

    @Test
    fun `rules lose the numbers their owner typed`() {
        assertEquals(listOf("Be kind.", "2 posts a day", "No ads"), rulesOf(space(rules = "1. Be kind.\n\n2 posts a day\n- No ads\n")))
        assertEquals(emptyList(), rulesOf(space()))
    }

    @Test
    fun `asking to join shows the request, and leaving closes the question`() {
        val loader = loader()
        database.answers["space_page"] = spaceJson("\"pending\"")
        loader.join()
        assertEquals("pending", loader.page.page?.space?.viewer?.membership)
        loader.leave()
        assertEquals(1, loader.acting.value.left)
    }

    @Test
    fun `a refused join says why and changes nothing`() {
        val loader = loader()
        database.problems["join_space"] = DataProblem.NotAllowed
        loader.join()
        assertEquals(SpaceProblem(SpaceRefusal.NotActive), loader.acting.value.problem)
        assertNull(loader.page.page?.space?.viewer?.membership)
    }

    @Test
    fun `a refusal is read by its code`() {
        assertEquals(SpaceProblem(SpaceRefusal.Age), spaceProblemFor(DataResult.Failure(DataProblem.NotAllowed, "space:age")))
        val wait = DataResult.Failure(DataProblem.TooMany, "wait_minutes:5")
        assertEquals(SpaceProblem(SpaceRefusal.TooMany, 5), spaceProblemFor(wait))
    }
}
