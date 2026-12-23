/* A class's page, its shared stories and the points of a chapter (S1-E16-25). */
package tech.ghemotoc.android.classes

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.android.home.storyJson
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.data.SignInState
import tech.ghemotoc.ui.classes.ChapterPointsLoader
import tech.ghemotoc.ui.classes.ClassProblem
import tech.ghemotoc.ui.classes.ClassRepository
import tech.ghemotoc.ui.classes.ClassRoomLoader

private const val RUNNING = """{"id":"c1","name":"Spring stories","phase":"open","can_join":true}"""
private const val TEACHER_POINTS = """{"role":"teacher","teacher_max":10,"teacher":{"id":"m","points":7}}"""

class ClassLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val signIn = MutableStateFlow(SignInState.SignedIn)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "class_competitions" to """{"winners_allowed":true,"running":$RUNNING,"published":[]}""",
            "class_points_summary" to """{"enabled":true,"role":"pupil","budget":10,"left":4,"given":[]}""",
            "class_space_stories" to "[${storyJson("salt")}]",
            "class_space_assignments" to """[{"number":3,"due_at":"2027-01-14T10:00:00Z"},{"number":4,"due_at":null}]""",
            "class_winner_notice" to """{"competition_id":"c0","name":"Autumn","teacher_name":"runa"}""",
            "dismiss_class_winner_notice" to "{}",
            "join_class_competition" to "{}",
            "class_chapter_points" to TEACHER_POINTS,
            "set_teacher_points" to "{}",
        ),
    )
    private val classes = ClassRepository(database)

    private fun room() = ClassRoomLoader(scope, signIn, classes, "class-8b")

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a pupil sees the contest, their points, the stories and when a thread is due`() {
        val page = assertNotNull(room().page.page)
        assertEquals("Spring stories", page.contests?.running?.name)
        assertEquals(4, page.points?.left)
        assertEquals(1, page.storyCount)
        assertEquals(mapOf(3L to "2027-01-14T10:00:00Z"), page.dueDays)
    }

    @Test
    fun `a visitor is told nothing, and nothing is asked for them`() {
        signIn.value = SignInState.SignedOut
        assertNull(room().page.page?.contests)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `a part that doesn't load leaves the others on the page`() {
        database.problems["class_points_summary"] = DataProblem.Offline
        val page = assertNotNull(room().page.page)
        assertTrue(page.isPartMissing)
        assertNull(page.points)
        assertEquals(1, page.storyCount)
    }

    @Test
    fun `points that are off are not on the page`() {
        database.answers["class_points_summary"] = """{"enabled":false}"""
        assertNull(room().page.page?.points)
    }

    @Test
    fun `the winner's window goes for good once it is closed`() {
        val room = room()
        room.winnerSeen(assertNotNull(room.page.page?.winner))
        assertNull(room.page.page?.winner)
        assertTrue("dismiss_class_winner_notice" in database.asked)
    }

    @Test
    fun `entering a contest shows what the database says next, and a refusal says why`() {
        val room = room()
        val contest = assertNotNull(room.page.page?.contests?.running)
        database.answers["class_competitions"] = """{"running":{"id":"c1","name":"Spring stories","is_entrant":true,"can_leave":true}}"""
        room.enter(contest)
        assertEquals(true, room.page.page?.contests?.running?.isEntrant)
        database.problems["join_class_competition"] = DataProblem.TooMany
        room.enter(contest)
        assertEquals(ClassProblem.TooMany, room.acting.value.problem)
    }

    @Test
    fun `a teacher who gave points can take them back`() {
        val loader = ChapterPointsLoader(scope, classes, "chapter-1")
        assertEquals(7, loader.state.value.points?.teacher?.points)
        database.answers["class_chapter_points"] = """{"role":"teacher","teacher_max":10,"teacher":null}"""
        loader.setTeacher(null, "")
        assertNull(loader.state.value.points?.teacher)
        assertEquals(1, loader.state.value.saved)
    }

    @Test
    fun `points that weren't saved keep the window open with the reason`() {
        val loader = ChapterPointsLoader(scope, classes, "chapter-1")
        database.problems["set_teacher_points"] = DataProblem.Offline
        loader.setTeacher(8, "Strong ending")
        assertEquals(0, loader.state.value.saved)
        assertEquals(ClassProblem.Unreachable, loader.state.value.problem)
        assertEquals(7, loader.state.value.points?.teacher?.points)
    }
}
