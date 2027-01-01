/*
 * What the empty page of a class's shared stories asks for: a story to share, a new one, or nothing.
 * Who calls it: the test run. What it calls next: ClassStoriesLoader, with prepared answers.
 */
package tech.ghemotoc.android.classes

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.serialization.KSerializer
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.home.storyJson
import tech.ghemotoc.data.DataJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.DataResult
import tech.ghemotoc.data.MyProfileRepository
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.data.TableReads
import tech.ghemotoc.ui.classes.ClassRepository
import tech.ghemotoc.ui.classes.ClassStoriesLoader
import tech.ghemotoc.ui.classes.ClassStoriesPage
import tech.ghemotoc.ui.spaces.SpaceRepository

private const val WRITER = "get_writer_profile"

/** The class as the database answers it. */
private fun classJson(membership: String, isLocked: Boolean = false) =
    """{"id":"c","slug":"class-8b","name":"8B","forum_slug":"space-class-8b","is_locked":$isLocked,
    "viewer":{"membership":"$membership","can_read":true}}"""

/** A writer with one published story for each slug. */
private fun writerJson(vararg slugs: String) =
    """{"handle":"lia","counts":{"stories":${slugs.size}},"stories":[${slugs.joinToString(",") { storyJson(it) }}]}"""

/** The one table that is read: the member's own row. */
private object OwnRow : TableReads {
    override suspend fun <R> rows(table: String, columns: String, row: KSerializer<R>): DataResult<List<R>> =
        DataResult.Success(listOf(DataJson.decodeFromString(row, """{"handle":"lia"}""")))

    override suspend fun <R> rowsWhere(
        table: String,
        columns: String,
        column: String,
        value: String,
        row: KSerializer<R>,
    ): DataResult<List<R>> = rows(table, columns, row)
}

class ClassStoriesLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "class_space_stories" to "[]",
            "space_page" to classJson("member"),
            WRITER to writerJson(),
            "writer_follow_state" to """{"follower_count":0}""",
        ),
    )

    private fun page(): ClassStoriesPage = assertNotNull(
        ClassStoriesLoader(
            scope,
            MutableStateFlow(SignInState.SignedIn),
            ClassRepository(database),
            SpaceRepository(database),
            MyProfileRepository(database, OwnRow),
            "class-8b",
        ).page.page,
    )

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a member without a published story is offered a new one`() {
        val page = page()
        assertTrue(page.canShare)
        assertFalse(page.hasOwnStory)
    }

    @Test
    fun `a member with a published story is asked to share it`() {
        database.answers[WRITER] = writerJson("salt")
        assertTrue(page().hasOwnStory)
    }

    @Test
    fun `a member whose stories can't be read still gets Share a story`() {
        database.problems[WRITER] = DataProblem.Offline
        assertTrue(page().hasOwnStory)
    }

    @Test
    fun `a teacher and a member of a closed class can't share, so their stories aren't read`() {
        listOf(classJson("owner"), classJson("member", isLocked = true)).forEach { answer ->
            database.answers["space_page"] = answer
            assertFalse(page().canShare)
        }
        assertEquals(0, database.asked.count { it == WRITER })
    }

    @Test
    fun `the member's stories aren't read once the class has one`() {
        database.answers["class_space_stories"] = "[${storyJson("salt")}]"
        assertTrue(page().hasOwnStory)
        assertEquals(0, database.asked.count { it == WRITER })
    }
}
