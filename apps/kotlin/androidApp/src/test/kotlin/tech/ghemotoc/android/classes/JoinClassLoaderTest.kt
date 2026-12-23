/* Looking a class code up and joining with it (S1-E16-25). */
package tech.ghemotoc.android.classes

import kotlin.test.AfterTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancel
import tech.ghemotoc.android.home.FakeHomeDatabase
import tech.ghemotoc.data.DataProblem
import tech.ghemotoc.ui.classes.ClassProblem
import tech.ghemotoc.ui.classes.ClassRepository
import tech.ghemotoc.ui.classes.CodeProblem
import tech.ghemotoc.ui.classes.JoinClassLoader

class JoinClassLoaderTest {
    private val scope = CoroutineScope(Job() + Dispatchers.Unconfined)
    private val database = FakeHomeDatabase(
        mutableMapOf(
            "class_invite_preview" to """{"status":"valid","space":{"slug":"class-8b","name":"8B"}}""",
            "join_class_space" to """{"slug":"class-8b","can_read":true}""",
        ),
    )
    private val joining = JoinClassLoader(scope, ClassRepository(database))

    @AfterTest
    fun stop() = scope.cancel()

    @Test
    fun `a good code shows the class, and joining opens it`() {
        joining.find("AB12CD34")
        assertEquals("8B", joining.state.value.invite?.name)
        joining.join()
        assertEquals("class-8b", joining.state.value.joined?.slug)
        assertEquals(true, joining.state.value.joined?.canRead)
    }

    @Test
    fun `an empty field asks nothing of the database`() {
        joining.find("  ")
        assertEquals(CodeProblem.Empty, joining.state.value.codeProblem)
        assertEquals(emptyList(), database.asked)
    }

    @Test
    fun `an ended, an unknown and an unread code each say what is wrong`() {
        database.answers["class_invite_preview"] = """{"status":"ended"}"""
        joining.find("AB12CD34")
        assertEquals(CodeProblem.Ended, joining.state.value.codeProblem)
        database.answers["class_invite_preview"] = """{"status":"unknown"}"""
        joining.find("AB12CD34")
        assertEquals(CodeProblem.Unknown, joining.state.value.codeProblem)
        database.problems["class_invite_preview"] = DataProblem.Offline
        joining.find("AB12CD34")
        assertEquals(CodeProblem.NotLoaded, joining.state.value.codeProblem)
        joining.typing()
        assertNull(joining.state.value.codeProblem)
    }

    @Test
    fun `a refused join keeps the class on the page and says why`() {
        joining.find("AB12CD34")
        database.problems["join_class_space"] = DataProblem.NotAllowed
        joining.join()
        assertEquals("8B", joining.state.value.invite?.name)
        assertEquals(ClassProblem.NotActive, joining.state.value.joinProblem)
    }
}
